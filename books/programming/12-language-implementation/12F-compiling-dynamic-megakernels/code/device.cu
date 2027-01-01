#include <cuda_runtime.h>
#include <cstdint>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <vector>
using Word = unsigned;

static void check(cudaError_t status) {
    if (status != cudaSuccess) {
        std::cerr << cudaGetErrorString(status) << '\n';
        std::exit(1);
    }
}
static std::vector<Word> read(std::istream& in, unsigned count) {
    std::vector<Word> out(count);
    for (auto& x : out) if (!(in >> x)) std::exit(2);
    return out;
}
static Word* copy_device(const std::vector<Word>& v) {
    Word* device;
    const auto bytes = v.empty() ? sizeof(Word) : v.size() * sizeof(Word);
    check(cudaMalloc(&device, bytes));
    if (!v.empty()) check(cudaMemcpy(device, v.data(), bytes, cudaMemcpyHostToDevice));
    return device;
}
__device__ void task(Word* out, const Word* offsets, const Word* parents,
                     unsigned width, unsigned col, unsigned id) {
    Word v = 17u * id + col;
    for (unsigned j = offsets[id]; j < offsets[id + 1]; ++j)
        v += out[parents[j] * width + col];
    out[id * width + col] = v;
}
__global__ void level(Word* out, const Word* order, const Word* offsets,
                      const Word* parents, unsigned width, unsigned first) {
    const unsigned col = blockIdx.x * blockDim.x + threadIdx.x;
    if (col < width) task(out, offsets, parents, width, col, order[first + blockIdx.y]);
}
__global__ void persistent(Word* out, const Word* order, const Word* ends,
                           const Word* offsets, const Word* parents, unsigned width, unsigned count) {
    const unsigned col = blockIdx.x * blockDim.x + threadIdx.x;
    for (unsigned l = 0; l < count; ++l) {
        if (col < width) {
            for (unsigned j = ends[l]; j < ends[l + 1]; ++j)
                task(out, offsets, parents, width, col, order[j]);
        }
        __syncthreads();
    }
}
int main(int argc, char** argv) {
    if (argc != 2) return 2;
    std::ifstream in(argv[1]);
    unsigned n, width, count;
    if (!(in >> n >> width >> count) || n == 0 || n > 128 ||
        width == 0 || width > 65535 || count == 0 || count > n) return 2;
    const auto order = read(in, n);
    const auto ends = read(in, count + 1);
    const auto offsets = read(in, n + 1);
    if (ends[0] != 0 || ends.back() != n || offsets[0] != 0 || offsets.back() > n * 4) return 2;
    for (unsigned i = 0; i < count; ++i) if (ends[i] >= ends[i + 1]) return 2;
    for (unsigned i = 0; i < n; ++i)
        if (offsets[i + 1] < offsets[i] || offsets[i + 1] - offsets[i] > 4) return 2;
    const auto parents = read(in, offsets.back());
    Word extra;
    if (in >> extra || !in.eof()) return 2;
    std::vector<unsigned> done(n, count);
    for (unsigned l = 0; l < count; ++l) {
        for (unsigned q = ends[l]; q < ends[l + 1]; ++q) {
            const unsigned id = order[q];
            if (id >= n || done[id] != count) return 2;
            for (unsigned j = offsets[id]; j < offsets[id + 1]; ++j) {
                if (parents[j] >= n || done[parents[j]] >= l) return 2;
                for (unsigned k = offsets[id]; k < j; ++k) if (parents[k] == parents[j]) return 2;
            }
            done[id] = l;
        }
    }
    int devices = 0;
    const auto status = cudaGetDeviceCount(&devices);
    if (status == cudaErrorNoDevice || status == cudaErrorInsufficientDriver ||
        (status == cudaSuccess && !devices)) {
        std::cerr << "CUDA unavailable: " << cudaGetErrorString(status) << "; devices=" << devices << '\n';
        return 77;
    }
    check(status);
    cudaDeviceProp props{};
    int driver, runtime;
    check(cudaGetDeviceProperties(&props, 0));
    check(cudaDriverGetVersion(&driver));
    check(cudaRuntimeGetVersion(&runtime));
    std::cerr << props.name << " sm=" << props.major << props.minor
              << " driver=" << driver << " runtime=" << runtime << '\n';
    Word* out;
    check(cudaMalloc(&out, n * width * sizeof(Word)));
    Word *d_order = copy_device(order), *d_ends = copy_device(ends);
    Word *d_offsets = copy_device(offsets), *d_parents = copy_device(parents);
    std::vector<Word> reference(n * width), got(n * width);
    for (unsigned col = 0; col < width; ++col) {
        for (unsigned id : order) {
            std::uint64_t value = 17ull * id + col;
            for (unsigned j = offsets[id]; j < offsets[id + 1]; ++j)
                value += reference[parents[j] * width + col];
            reference[id * width + col] = static_cast<Word>(value);
        }
    }
    cudaEvent_t a, z;
    check(cudaEventCreate(&a));
    check(cudaEventCreate(&z));
    const unsigned blocks = (width + 127) / 128;
    const auto timed = [&](bool resident) {
        check(cudaEventRecord(a));
        if (resident) persistent<<<blocks,128>>>(out,d_order,d_ends,d_offsets,d_parents,width,count);
        else for (unsigned l = 0; l < count; ++l)
            level<<<dim3(blocks,ends[l+1]-ends[l]),128>>>(out,d_order,d_offsets,d_parents,width,ends[l]);
        check(cudaGetLastError());
        check(cudaEventRecord(z));
        check(cudaEventSynchronize(z));
        float ms = 0;
        check(cudaEventElapsedTime(&ms,a,z));
        check(cudaMemcpy(got.data(),out,n*width*sizeof(Word),cudaMemcpyDeviceToHost));
        if (got != reference) std::exit(4);
        return ms * 1000;
    };
    timed(false);
    timed(true);
    std::cout << "tasks,width,levels,pair,first,staged_us,persistent_us\n";
    for (unsigned i = 0; i < 9; ++i) {
        float s,p;
        if (i % 2) { p = timed(true); s = timed(false); }
        else { s = timed(false); p = timed(true); }
        std::cout << n << ',' << width << ',' << count << ',' << i << ','
                  << (i%2 ? "persistent" : "staged") << ',' << s << ',' << p << '\n';
    }
    check(cudaEventDestroy(a));
    check(cudaEventDestroy(z));
    for (auto* ptr : {out,d_order,d_ends,d_offsets,d_parents}) check(cudaFree(ptr));
}
