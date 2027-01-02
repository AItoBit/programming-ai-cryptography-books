#include <cuda_runtime.h>
#include "protocol.hpp"
#include <iomanip>
#include <iostream>

static void check(cudaError_t status) {
    if (status != cudaSuccess) throw std::runtime_error(cudaGetErrorString(status));
}

struct DeviceBuffer {
    float *data = nullptr;
    explicit DeviceBuffer(std::size_t count) { check(cudaMalloc(&data, count * sizeof(float))); }
    ~DeviceBuffer() { cudaFree(data); }
    DeviceBuffer(const DeviceBuffer &) = delete;
    DeviceBuffer &operator=(const DeviceBuffer &) = delete;
};

struct Event {
    cudaEvent_t handle{};
    Event() { check(cudaEventCreate(&handle)); }
    ~Event() { cudaEventDestroy(handle); }
    Event(const Event &) = delete;
    Event &operator=(const Event &) = delete;
};

__global__ void apply_kernel(const float *input, float *output, std::size_t n, int rounds) {
    const std::size_t cell = static_cast<std::size_t>(blockIdx.x) * blockDim.x + threadIdx.x;
    if (cell >= n) return;
    float x = input[cell];
    for (int step = 0; step < rounds; ++step) x = __fmaf_rn(x, 0.5f, 0.25f);
    output[cell] = x;
}

static void measure(const Workload &w) {
    constexpr unsigned threads = 256;
    const auto blocks = static_cast<unsigned>((w.cells + threads - 1) / threads);
    const auto input = make_input(w.cells);
    std::vector<float> out(w.cells);
    const auto bytes = w.cells * sizeof(float);
    DeviceBuffer src(w.cells), dst(w.cells);
    check(cudaMemcpy(src.data, input.data(), bytes, cudaMemcpyHostToDevice));

    apply_kernel<<<blocks, threads>>>(src.data, dst.data, w.cells, w.rounds);
    check(cudaGetLastError());
    check(cudaMemcpy(out.data(), dst.data, bytes, cudaMemcpyDeviceToHost));
    if (!agrees(input, out, w.rounds)) throw std::runtime_error("warm-up check failed");

    Event begin, end;
    for (int i = 1; i <= samples; ++i) {
        check(cudaEventRecord(begin.handle));
        apply_kernel<<<blocks, threads>>>(src.data, dst.data, w.cells, w.rounds);
        check(cudaGetLastError());
        check(cudaEventRecord(end.handle));
        check(cudaEventSynchronize(end.handle));
        float ms = 0;
        check(cudaEventElapsedTime(&ms, begin.handle, end.handle));
        check(cudaMemcpy(out.data(), dst.data, bytes, cudaMemcpyDeviceToHost));
        if (!(ms > 0) || !agrees(input, out, w.rounds))
            throw std::runtime_error("timed result failed validation or clock resolution");
        std::cout << "cuda," << w.name << ',' << w.cells << ',' << w.rounds << ',' << i
                  << ',' << std::fixed << std::setprecision(3)
                  << static_cast<double>(ms) * 1.0e6 << '\n';
    }
}

int main(int argc, char **argv) {
    const bool probe = argc == 2 && std::string(argv[1]) == "--probe";
    if (argc != 1 && !probe) return 64;
    int count = 0;
    auto status = cudaGetDeviceCount(&count);
    if (status != cudaSuccess || count == 0) {
        std::cerr << "No CUDA device available: " << cudaGetErrorString(status)
                  << ", count=" << count << '\n';
        return 77;
    }
    try {
        cudaDeviceProp prop{};
        check(cudaGetDeviceProperties(&prop, 0));
        int driver = 0, runtime = 0;
        check(cudaDriverGetVersion(&driver));
        check(cudaRuntimeGetVersion(&runtime));
        std::cerr << "Device=" << prop.name << ", capability=" << prop.major << '.' << prop.minor
                  << ", driver=" << driver << ", runtime=" << runtime << '\n';
        if (probe) return 0;
        std::cout << "backend,workload,cells,rounds,trial,elapsed_ns\n";
        for (const auto &w : workloads) measure(w);
    } catch (const std::exception &failure) {
        std::cerr << failure.what() << '\n';
        return 1;
    }
}
