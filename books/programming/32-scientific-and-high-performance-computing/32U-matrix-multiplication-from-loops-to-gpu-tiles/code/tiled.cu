#include <cuda_runtime.h>

#include "tile.cuh"

#include <algorithm>
#include <array>
#include <cmath>
#include <iomanip>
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

__global__ void multiply_naive(const int* a, const int* b, int* c,
                               int m, int k, int n) {
    const int row = blockIdx.y * blockDim.y + threadIdx.y;
    const int column = blockIdx.x * blockDim.x + threadIdx.x;
    if (!inside(row, column, m, n)) return;

    int sum = 0;
    for (int p = 0; p < k; ++p) sum += a[row * k + p] * b[p * n + column];
    c[row * n + column] = sum;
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

class Event {
public:
    Event() { check(cudaEventCreate(&handle), "cudaEventCreate"); }
    ~Event() { cudaEventDestroy(handle); }
    Event(const Event&) = delete;
    Event& operator=(const Event&) = delete;
    cudaEvent_t handle{};
};

class Product {
public:
    Product(int m, int k, int n)
        : m(m), k(k), n(n), a(m * k), b(k * n), result(m * n), expected(m * n),
          da(a.size()), db(b.size()), dc(result.size()) {
        // Each accumulation term has magnitude at most 15 for these inputs.
        for (int i = 0; i < m * k; ++i) a[i] = i % 11 - 5;
        for (int j = 0; j < k * n; ++j) b[j] = 3 - j % 7;
        for (int i = 0; i < m; ++i) {
            for (int j = 0; j < n; ++j) {
                for (int p = 0; p < k; ++p) {
                    expected[i * n + j] += a[i * k + p] * b[p * n + j];
                }
            }
        }
        check(cudaMemcpy(da.data, a.data(), da.bytes, cudaMemcpyHostToDevice), "copy A");
        check(cudaMemcpy(db.data, b.data(), db.bytes, cudaMemcpyHostToDevice), "copy B");
    }

    template <int Width, bool Tiled>
    void launch() const {
        const dim3 grid(blocks_for(n, Width), blocks_for(m, Width));
        const dim3 block(Width, Width);
        if constexpr (Tiled) {
            multiply_tiles<Width><<<grid, block>>>(da.data, db.data, dc.data, m, k, n);
        } else {
            multiply_naive<<<grid, block>>>(da.data, db.data, dc.data, m, k, n);
        }
        check(cudaGetLastError(), "kernel launch");
    }

    template <int Width, bool Tiled>
    void verify() {
        check(cudaMemset(dc.data, 0x7f, dc.bytes), "fill output with sentinel");
        launch<Width, Tiled>();
        check(cudaDeviceSynchronize(), "kernel execution");
        check(cudaMemcpy(result.data(), dc.data, dc.bytes, cudaMemcpyDeviceToHost), "copy C");
        for (int i = 0; i < m; ++i) {
            for (int j = 0; j < n; ++j) {
                if (result[i * n + j] != expected[i * n + j]) {
                    throw std::runtime_error("CPU and GPU disagree at output cell "
                                             + std::to_string(i) + "," + std::to_string(j));
                }
            }
        }
    }

    const int m, k, n;

private:
    std::vector<int> a, b, result, expected;
    DeviceBuffer da, db, dc;
};

template <int Width>
void verify_shape(int m, int k, int n) {
    Product product(m, k, n);
    product.verify<Width, false>();
    product.verify<Width, true>();
}

template <int Width, bool Tiled>
float time_batch(const Product& product, const Event& start, const Event& stop) {
    constexpr int launches = 20;
    check(cudaEventRecord(start.handle), "record start");
    for (int i = 0; i < launches; ++i) product.launch<Width, Tiled>();
    check(cudaEventRecord(stop.handle), "record stop");
    check(cudaEventSynchronize(stop.handle), "wait for timed batch");
    float elapsed = 0;
    check(cudaEventElapsedTime(&elapsed, start.handle, stop.handle), "get elapsed time");
    if (!std::isfinite(elapsed) || elapsed <= 0) {
        throw std::runtime_error("timing did not return a positive finite duration");
    }
    return elapsed / launches;
}

void benchmark() {
    constexpr int width = 16;
    Product product(513, 257, 385);
    product.verify<width, false>();
    product.verify<width, true>();
    for (int i = 0; i < 5; ++i) {
        product.launch<width, false>();
        product.launch<width, true>();
    }
    check(cudaDeviceSynchronize(), "complete warm-up");

    int device = 0;
    int driver = 0, runtime = 0;
    cudaDeviceProp properties{};
    check(cudaGetDevice(&device), "get active device");
    check(cudaGetDeviceProperties(&properties, device), "get device properties");
    check(cudaDriverGetVersion(&driver), "get driver version");
    check(cudaRuntimeGetVersion(&runtime), "get runtime version");
    std::cout << properties.name << " | driver API " << driver << " | runtime " << runtime
              << " | shape " << product.m << 'x' << product.k << 'x' << product.n
              << " | width " << width << '\n';

    Event start, stop;
    std::array<float, 7> naive{}, tiled{};
    for (std::size_t i = 0; i < naive.size(); ++i) {
        if (i % 2 == 0) {
            naive[i] = time_batch<width, false>(product, start, stop);
            tiled[i] = time_batch<width, true>(product, start, stop);
        } else {
            tiled[i] = time_batch<width, true>(product, start, stop);
            naive[i] = time_batch<width, false>(product, start, stop);
        }
    }
    std::cout << "kernel,sample,ms_per_launch\n" << std::fixed << std::setprecision(6);
    for (std::size_t i = 0; i < naive.size(); ++i) {
        std::cout << "naive," << i << ',' << naive[i] << '\n';
        std::cout << "tiled," << i << ',' << tiled[i] << '\n';
    }
}

int main(int argc, char** argv) {
    try {
        if (argc > 2 || (argc == 2 && std::string(argv[1]) != "--benchmark")) {
            std::cerr << "Usage: tiled [--benchmark]\n";
            return 2;
        }
        verify_shape<2>(2, 3, 2);
        verify_shape<16>(1, 1, 1);
        verify_shape<16>(16, 16, 16);
        verify_shape<16>(17, 19, 21);
        verify_shape<16>(35, 7, 2);
        std::cout << "Both kernels agree with the CPU reference on all five shapes.\n";
        if (argc == 2) benchmark();
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
