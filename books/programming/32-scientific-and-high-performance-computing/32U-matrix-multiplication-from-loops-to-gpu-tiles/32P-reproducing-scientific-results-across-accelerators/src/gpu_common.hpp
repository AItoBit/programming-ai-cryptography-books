// Shared by cuda.cu and hip.cpp. Compile one backend into each executable.
#pragma once
#include <chrono>
#include <cstdio>
#include <exception>
#include <stdexcept>
#include <string>

namespace {
constexpr int group_size = 256;
constexpr int warmups = 3;
constexpr int groups(int n) { return (n + group_size - 1) / group_size; }

// One cell per thread, including cells on the physical boundary. All inputs
// come from x. Writing y can never change a neighbor read by another thread.
__global__ void stencil5(const float* x, float* y, int h, int w) {
    const int k = blockIdx.x * blockDim.x + threadIdx.x;
    if (k >= h * w) return;
    const int j = k % w;
    const float north = k >= w ? x[k-w] : 0.0f;
    const float south = k < (h-1)*w ? x[k+w] : 0.0f;
    const float west  = j > 0 ? x[k-1] : 0.0f;
    const float east  = j+1 < w ? x[k+1] : 0.0f;
    const float a = north + south;
    const float b = west + east;
    y[k] = 0.5f * x[k] + 0.125f * (a + b);
}

// A stride-halving tree has the same dependencies on 32- and 64-lane
// hardware. Padded lanes participate in every barrier, even in the tail.
__global__ void reduce256(const float* in, float* out, int n) {
    __shared__ float tile[group_size];
    const int t = threadIdx.x;
    const int k = blockIdx.x * group_size + t;
    tile[t] = k < n ? in[k] : 0.0f;
    __syncthreads();
    for (int stride = group_size/2; stride > 0; stride /= 2) {
        if (t < stride) tile[t] += tile[t+stride];
        __syncthreads();
    }
    if (t == 0) out[blockIdx.x] = tile[0];
}

void check(ACC_API(Error_t) rc, const char* operation) {
    if (rc != ACC_API(Success))
        throw std::runtime_error(std::string(operation) + ": " + ACC_API(GetErrorString)(rc));
}

class Buffer {
public:
    float* data = nullptr;
    explicit Buffer(int count) {
        void* ptr = nullptr;
        check(ACC_API(Malloc)(&ptr, sizeof(float)*count), "allocate device buffer");
        data = static_cast<float*>(ptr);
    }
    ~Buffer() { if (data) (void)ACC_API(Free)(data); }
    Buffer(const Buffer&) = delete;
    Buffer& operator=(const Buffer&) = delete;
};

#define ACC_STRING2(x) #x
#define ACC_STRING(x) ACC_STRING2(x)
void describe(int index, int n, char* info, int size) {
    int count = 0;
    check(ACC_API(GetDeviceCount)(&count), "enumerate devices");
    if (index < 0 || index >= count)
        throw std::invalid_argument("GPU index outside visible device list");
    check(ACC_API(SetDevice)(index), "select device");
    DeviceProperties p{};
    check(ACC_API(GetDeviceProperties)(&p, index), "query device");
    if (p.maxThreadsPerBlock < group_size || p.maxThreadsDim[0] < group_size ||
        p.maxGridSize[0] < groups(n) || p.sharedMemPerBlock < group_size*sizeof(float))
        throw std::runtime_error("device cannot execute the fixed 256-thread schedule");
    int driver = 0, runtime = 0;
    check(ACC_API(DriverGetVersion)(&driver), "query driver");
    check(ACC_API(RuntimeGetVersion)(&runtime), "query runtime");
    char pci[32] = {};
    if (ACC_API(DeviceGetPCIBusId)(pci, sizeof(pci), index) != ACC_API(Success)) {
        (void)ACC_API(GetLastError)();
        std::snprintf(pci, sizeof(pci), "unavailable");
    }
#ifdef ACC_ON_AMD
    const char* api = "HIP";
    const char* arch = p.gcnArchName;
    const char* compiler = "HIP " ACC_STRING(HIP_VERSION_MAJOR) "."
        ACC_STRING(HIP_VERSION_MINOR) "." ACC_STRING(HIP_VERSION_PATCH)
        " Clang " __clang_version__;
#else
    const char* api = "CUDA";
    char arch[32];
    std::snprintf(arch, sizeof(arch), "sm_%d%d", p.major, p.minor);
#if defined(__CUDACC_VER_MAJOR__)
    const char* compiler = "nvcc " ACC_STRING(__CUDACC_VER_MAJOR__) "."
        ACC_STRING(__CUDACC_VER_MINOR__) "." ACC_STRING(__CUDACC_VER_BUILD__);
#elif defined(__clang__)
    const char* compiler = "Clang " __clang_version__;
#else
    const char* compiler = "unknown";
#endif
#endif
    const int written = std::snprintf(info, size,
        "%s device_index=%d device=%s pci=%s arch=%s multiprocessors=%d "
        "warp_size=%d memory_bytes=%llu driver_api=%d runtime_api=%d "
        "compiler=%s group_size=256 warmups=3",
        api, index, p.name, pci, arch, p.multiProcessorCount, p.warpSize,
        static_cast<unsigned long long>(p.totalGlobalMem), driver, runtime, compiler);
    if (written < 0 || written >= size)
        throw std::runtime_error("metadata buffer too small");
}
} // namespace

extern "C" int run_gpu(const float* x, float* y, float* sum, int h, int w,
                       int device, int trials, double* ms, char* info, int info_len) {
    if (!info || info_len <= 0) return 1;
    try {
        if (!x || !y || !sum || !ms || h < 1 || w < 1 || trials < 1 ||
            static_cast<long long>(h)*w > 16777216)
            throw std::invalid_argument("invalid pointers, grid size or trial count");
        const int n = h*w;
        describe(device, n, info, info_len);
        Buffer input(n), field(n), partial0(groups(n)), partial1(groups(n));
        using Clock = std::chrono::steady_clock;
        for (int r = -warmups; r < trials; ++r) {
            const auto begin = Clock::now();
            check(ACC_API(Memcpy)(input.data, x, sizeof(float)*n, ACC_API(MemcpyHostToDevice)),
                  "upload x");
            stencil5<<<groups(n), group_size>>>(input.data, field.data, h, w);
            check(ACC_API(GetLastError)(), "launch stencil");
            // Use the default stream for every pass. Kernel boundaries order
            // partials across blocks. The original field stays available for audit.
            const float* current = field.data;
            float* next = partial0.data;
            int count = n;
            do {
                const int blocks = groups(count);
                reduce256<<<blocks, group_size>>>(current, next, count);
                check(ACC_API(GetLastError)(), "launch reduction");
                count = blocks;
                current = next;
                next = (next == partial0.data ? partial1.data : partial0.data);
            } while (count > 1);
            check(ACC_API(Memcpy)(y, field.data, sizeof(float)*n, ACC_API(MemcpyDeviceToHost)),
                  "download y");
            check(ACC_API(Memcpy)(sum, current, sizeof(float), ACC_API(MemcpyDeviceToHost)),
                  "download sum");
            check(ACC_API(DeviceSynchronize)(), "synchronize device");
            const auto end = Clock::now();
            if (r >= 0) ms[r] = std::chrono::duration<double, std::milli>(end-begin).count();
        }
        return 0;
    } catch (const std::exception& e) {
        std::snprintf(info, info_len, "%s", e.what());
        return 1;
    } catch (...) {
        std::snprintf(info, info_len, "unknown GPU error");
        return 2;
    }
}
