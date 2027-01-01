#include <cuda_runtime.h>
#include "chain.hpp"
#include <cstdlib>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>

using Word = std::uint32_t;
void check(cudaError_t e) {
    if (e != cudaSuccess) {
        std::cerr << cudaGetErrorString(e) << '\n';
        std::exit(1);
    }
}

__global__ void staged_kernel(const Word* in, Word* out, unsigned n, unsigned j) {
    const auto i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i < n) out[i] = stage(in[i], j);
}

__global__ void fused_kernel(const Word* in, Word* out, unsigned n, unsigned k) {
    const auto i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i >= n) return;
    Word x = in[i];
    for (unsigned j = 0; j < k; ++j) x = stage(x, j);
    out[i] = x;
}

int main(int argc, char** argv) {
    int devices = 0;
    const auto result = cudaGetDeviceCount(&devices);
    if (result == cudaErrorNoDevice || result == cudaErrorInsufficientDriver ||
        (result == cudaSuccess && devices == 0)) {
        std::cerr << "CUDA physical execution unavailable: " << cudaGetErrorString(result)
                  << "; devices=" << devices << '\n';
        return 77;
    }
    check(result);
    if (argc != 2) return 2;
    std::ifstream cases(argv[1]);
    if (!cases) return 2;
    cudaDeviceProp props{};
    int driver = 0, runtime = 0;
    check(cudaGetDeviceProperties(&props, 0));
    check(cudaDriverGetVersion(&driver));
    check(cudaRuntimeGetVersion(&runtime));
    std::cerr << props.name << " driver=" << driver << " runtime=" << runtime
              << " capability=" << props.major << '.' << props.minor << '\n';
    cudaEvent_t start, stop;
    check(cudaEventCreate(&start));
    check(cudaEventCreate(&stop));
    std::cout << "label,words,stages,sample,first,staged_us,fused_us,staged_model_us,fused_model_us\n";
    std::string label;
    unsigned n, k, cases_seen = 0;
    while (cases >> label >> n >> k) {
        if (n == 0 || n > (1u << 21) || k == 0 || k > 32) return 3;
        std::vector<Word> input(n), output(n);
        for (unsigned i = 0; i < n; ++i) input[i] = i * 0x9e3779b9u;
        const auto bytes = sizeof(Word) * n;
        Word *src, *a, *z;
        check(cudaMalloc(&src, bytes));
        check(cudaMalloc(&a, bytes));
        check(cudaMalloc(&z, bytes));
        check(cudaMemcpy(src, input.data(), bytes, cudaMemcpyHostToDevice));
        const auto sample = [&](bool fused) {
            Word* last;
            const unsigned grid = (n + 255) / 256;
            check(cudaEventRecord(start));
            if (fused) {
                fused_kernel<<<grid, 256>>>(src, z, n, k);
                last = z;
            } else {
                last = src;
                for (unsigned j = 0; j < k; ++j) {
                    Word* next = j % 2 == 0 ? a : z;
                    staged_kernel<<<grid, 256>>>(last, next, n, j);
                    last = next;
                }
            }
            check(cudaGetLastError());
            check(cudaEventRecord(stop));
            check(cudaEventSynchronize(stop));
            float ms = 0;
            check(cudaEventElapsedTime(&ms, start, stop));
            check(cudaMemcpy(output.data(), last, bytes, cudaMemcpyDeviceToHost));
            for (unsigned i = 0; i < n; ++i) {
                Word expected = input[i];
                for (unsigned j = 0; j < k; ++j)
                    expected = static_cast<Word>(((std::uint64_t(expected) + 3 + j) % (1ull << 32)) ^ (9 + 2*j));
                if (output[i] != expected) std::exit(4);
            }
            return 1000.0 * ms;
        };
        sample(false);
        sample(true);
        for (int i = 0; i < 9; ++i) {
            double a_us, b_us;
            if (i % 2 == 0) { a_us = sample(false); b_us = sample(true); }
            else { b_us = sample(true); a_us = sample(false); }
            std::cout << label << ',' << n << ',' << k << ',' << i << ','
                      << (i % 2 ? "fused" : "staged") << ','
                      << a_us << ',' << b_us << ',' << staged_us(n,k,4,320000) << ','
                      << fused_us(n,4,320000,0.00003) << '\n';
        }
        check(cudaFree(src));
        check(cudaFree(a));
        check(cudaFree(z));
        ++cases_seen;
    }
    check(cudaEventDestroy(start));
    check(cudaEventDestroy(stop));
    return cases.eof() && cases_seen == 5 ? 0 : 5;
}
