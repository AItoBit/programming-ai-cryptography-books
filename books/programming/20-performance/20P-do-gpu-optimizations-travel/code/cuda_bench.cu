#include <cuda_runtime.h>

#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <random>
#include <stdexcept>
#include <string>
#include <vector>
#include "kernel.cuh"

void checked(cudaError_t status) {
    if (status != cudaSuccess) throw std::runtime_error(cudaGetErrorString(status));
}

void csv(std::ostream& out, const std::string& value) {
    out << '"';
    for (char c : value) out << (c == '"' ? "\"\"" : std::string(1, c));
    out << '"';
}

struct Buffer {
    float* ptr = nullptr;
    explicit Buffer(size_t count) { checked(cudaMalloc(&ptr, count * sizeof(float))); }
    ~Buffer() { if (ptr) cudaFree(ptr); }
    Buffer(const Buffer&) = delete;
};

struct Events {
    cudaEvent_t start, end;
    Events() {
        checked(cudaEventCreate(&start));
        if (auto status = cudaEventCreate(&end); status != cudaSuccess) {
            cudaEventDestroy(start);
            checked(status);
        }
    }
    ~Events() { cudaEventDestroy(start); cudaEventDestroy(end); }
};

using Kernel = void (*)(const float*, float*, int, int);
template<int Threads, int Unroll>
void launch(const float* x, float* y, int rows, int cols) {
    row_sum<Threads, Unroll><<<rows, Threads>>>(x, y, cols);
}

struct Config { const char* name; Kernel go; };

constexpr Config configs[] = {
    {"c128u1", launch<128, 1>}, {"c128u2", launch<128, 2>},
    {"c256u1", launch<256, 1>}, {"c256u2", launch<256, 2>},
    {"c512u1", launch<512, 1>}, {"c512u2", launch<512, 2>}
};

int fixture(int r, int c) { return (r * 17 + c * 13) % 23 - 11; }

void collect(const cudaDeviceProp& props, int runtime, int driver, const std::string& uuid,
             const std::string& run, int rows, int cols) {
    std::vector<float> data(rows * cols);
    std::vector<float> expected(rows, 0), actual(rows);
    for (int r = 0; r < rows; ++r) {
        for (int c = 0; c < cols; ++c) {
            data[r * cols + c] = fixture(r, c);
            expected[r] += data[r * cols + c];
        }
    }
    Buffer x(data.size()), y(rows);
    checked(cudaMemcpy(x.ptr, data.data(), data.size()*sizeof(float), cudaMemcpyHostToDevice));
    for (const auto& config : configs) {
        config.go(x.ptr, y.ptr, rows, cols);
        checked(cudaGetLastError());
        checked(cudaMemcpy(actual.data(), y.ptr, rows*sizeof(float), cudaMemcpyDeviceToHost));
        if (actual != expected) throw std::runtime_error("reference mismatch for " + std::string(config.name));
        for (int i = 0; i < 10; ++i) config.go(x.ptr, y.ptr, rows, cols);
        checked(cudaGetLastError());
    }
    checked(cudaDeviceSynchronize());
    Events ev;
    std::mt19937 rng(20);
    auto order = std::vector<Config>(std::begin(configs), std::end(configs));
    for (const auto& phase : {std::pair{"tune", 5}, std::pair{"confirm", 9}}) {
        for (int rep = 1; rep <= phase.second; ++rep) {
            std::shuffle(order.begin(), order.end(), rng);
            for (const auto& config : order) {
                checked(cudaEventRecord(ev.start));
                for (int i = 0; i < 20; ++i) config.go(x.ptr, y.ptr, rows, cols);
                checked(cudaGetLastError());
                checked(cudaEventRecord(ev.end));
                checked(cudaEventSynchronize(ev.end));
                float batch = 0;
                checked(cudaEventElapsedTime(&batch, ev.start, ev.end));
                if (!std::isfinite(batch) || batch <= 0) throw std::runtime_error("invalid event duration");
                std::cout << "gpu,cuda,";
                csv(std::cout, props.name);
                std::cout << ",sm_" << props.major << props.minor << ',' << uuid << ','
                          << "nvcc-" << __CUDACC_VER_MAJOR__ << '.' << __CUDACC_VER_MINOR__
                          << '.' << __CUDACC_VER_BUILD__ << "/runtime-" << runtime << ',' << driver << ',';
                csv(std::cout, run);
                std::cout << ',' << rows << ',' << cols << ',' << config.name << ','
                          << phase.first << ',' << rep << ",20," << std::setprecision(10)
                          << batch / 20.0 << '\n';
            }
        }
    }
}

int main(int argc, char** argv) {
    try {
        if (argc != 2 || !*argv[1]) throw std::runtime_error("usage: cuda_bench RUN_ID");
        checked(cudaSetDevice(0));
        cudaDeviceProp props{};
        checked(cudaGetDeviceProperties(&props, 0));
        int driver = 0, runtime = 0;
        checked(cudaDriverGetVersion(&driver));
        checked(cudaRuntimeGetVersion(&runtime));
        static const char* hex = "0123456789abcdef";
        std::string uuid;
        for (unsigned char byte : props.uuid.bytes) {
            uuid += hex[byte >> 4];
            uuid += hex[byte & 15];
        }
        std::cout << "mode,backend,gpu,arch,device,toolchain,driver,run,rows,cols,config,phase,rep,launches,ms\n";
        for (auto [rows, cols] : {std::pair{257, 1023}, std::pair{512, 4096}, std::pair{509, 4097}})
            collect(props, runtime, driver, uuid, argv[1], rows, cols);
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
