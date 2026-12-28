#include <cuda_runtime.h>

#include "tile.cuh"

#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

// The lab uses small dimensions and entries between -5 and 5.
template <int Width>
__global__ void multiply_tiles(const int* a, const int* b, int* c,
                               int m, int k, int n) {
    __shared__ int left[Width][Width];
    __shared__ int right[Width][Width];
    const int x = threadIdx.x;
    const int y = threadIdx.y;
    const int row = blockIdx.y * Width + y;
    const int column = blockIdx.x * Width + x;
    int sum = 0;
    for (int start = 0; start < k; start += Width) {
        left[y][x] = load_or_zero(a, m, k, row, start + x);
        right[y][x] = load_or_zero(b, k, n, start + y, column);
        __syncthreads();
        for (int p = 0; p < Width; ++p) {
            sum += left[y][p] * right[p][x];
        }
        __syncthreads();
    }
    if (inside(row, column, m, n)) {
        c[row * n + column] = sum;
    }
}

void check(cudaError_t status, const char* operation) {
    if (status != cudaSuccess) {
        throw std::runtime_error(std::string(operation) + ": " + cudaGetErrorString(status));
    }
}

class DeviceBuffer {
public:
    explicit DeviceBuffer(std::size_t size) : bytes(size * sizeof(int)) {
        check(cudaMalloc(&data, bytes), "cudaMalloc");
    }
    ~DeviceBuffer() { cudaFree(data); }
    DeviceBuffer(const DeviceBuffer&) = delete;
    DeviceBuffer& operator=(const DeviceBuffer&) = delete;
    int* data = nullptr;
    const std::size_t bytes;
};

template <int Width>
void compare_with_cpu(int m, int k, int n) {
    std::vector<int> a(m * k), b(k * n), result(m * n);
    for (int i = 0; i < m * k; ++i) a[i] = i % 11 - 5;
    for (int j = 0; j < k * n; ++j) b[j] = 3 - j % 7;
    DeviceBuffer da(a.size()), db(b.size()), dc(result.size());
    check(cudaMemcpy(da.data, a.data(), da.bytes, cudaMemcpyHostToDevice), "copy A");
    check(cudaMemcpy(db.data, b.data(), db.bytes, cudaMemcpyHostToDevice), "copy B");

    const dim3 grid(blocks_for(n, Width), blocks_for(m, Width));
    multiply_tiles<Width><<<grid, dim3(Width, Width)>>>(da.data, db.data, dc.data, m, k, n);
    check(cudaGetLastError(), "kernel launch");
    check(cudaDeviceSynchronize(), "kernel execution");
    check(cudaMemcpy(result.data(), dc.data, dc.bytes, cudaMemcpyDeviceToHost), "copy C");

    for (int i = 0; i < m; ++i) {
        for (int j = 0; j < n; ++j) {
            int expected = 0;
            for (int p = 0; p < k; ++p) expected += a[i * k + p] * b[p * n + j];
            if (result[i * n + j] != expected) {
                throw std::runtime_error("CPU and GPU disagree at output cell "
                                         + std::to_string(i) + "," + std::to_string(j));
            }
        }
    }
}

int main() {
    try {
        compare_with_cpu<2>(2, 3, 2);
        compare_with_cpu<16>(1, 1, 1);
        compare_with_cpu<16>(16, 16, 16);
        compare_with_cpu<16>(17, 19, 21);
        compare_with_cpu<16>(35, 7, 2);
        std::cout << "Five GPU products agree with the CPU reference.\n";
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
