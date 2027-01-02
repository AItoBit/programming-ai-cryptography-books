#include <cuda_runtime.h>
#include <chrono>
#include <cstdlib>
#include <iomanip>
#include <iostream>

#define CHECK(call) do { cudaError_t e = (call); if (e != cudaSuccess) { \
    std::cerr << #call << ": " << cudaGetErrorString(e) << "\n"; std::exit(1); \
} } while (0)

__global__ void stage(unsigned *out, unsigned rounds, unsigned seed) {
    unsigned x = seed;
    for (unsigned i = 0; i < rounds; ++i) x = (17u * x + 23u) % 1000003u;
    *out = x;
}

unsigned reference(unsigned rounds, unsigned x) {
    for (unsigned i = 0; i < rounds; ++i) x = (17u * x + 23u) % 1000003u;
    return x;
}

double now_us() {
    using namespace std::chrono;
    static const auto origin = steady_clock::now();
    return duration<double, std::micro>(steady_clock::now() - origin).count();
}

double us(cudaEvent_t anchor, cudaEvent_t event) {
    float ms = 0;
    CHECK(cudaEventElapsedTime(&ms, anchor, event));
    return 1000.0 * ms;
}

int main() {
    int device, driver, runtime;
    cudaDeviceProp properties{};
    CHECK(cudaGetDevice(&device));
    CHECK(cudaGetDeviceProperties(&properties, device));
    CHECK(cudaDriverGetVersion(&driver));
    CHECK(cudaRuntimeGetVersion(&runtime));
    std::cerr << properties.name << ", driver=" << driver << ", runtime=" << runtime << "\n";
    cudaStream_t stream;
    CHECK(cudaStreamCreateWithFlags(&stream, cudaStreamNonBlocking));
    cudaEvent_t events[5];
    for (auto &event : events) CHECK(cudaEventCreate(&event));
    unsigned *out;
    CHECK(cudaMalloc(&out, 2 * sizeof(unsigned)));
    std::cout << std::fixed << std::setprecision(3)
              << "trial,mode,origin_lo,origin_hi,host_a,host_b,host_done,a_start,a_end,b_start,b_end\n";
    for (int trial = -4; trial < 24; ++trial) {
        for (int turn = 0; turn < 2; ++turn) {
            bool fence = ((trial + 4 + turn) % 2) == 0;
            unsigned rounds = ((trial + 4) % 3 == 0) ? 60000u : 6000u;
            double lo = now_us();
            CHECK(cudaEventRecord(events[0], stream));
            CHECK(cudaEventSynchronize(events[0]));
            double hi = now_us();
            CHECK(cudaEventRecord(events[1], stream));
            double ha = now_us();
            stage<<<1, 1, 0, stream>>>(out, rounds, 3);
            CHECK(cudaGetLastError());
            CHECK(cudaEventRecord(events[2], stream));
            if (fence) CHECK(cudaEventSynchronize(events[2]));
            CHECK(cudaEventRecord(events[3], stream));
            double hb = now_us();
            stage<<<1, 1, 0, stream>>>(out + 1, 6000, 5);
            CHECK(cudaGetLastError());
            CHECK(cudaEventRecord(events[4], stream));
            CHECK(cudaEventSynchronize(events[4]));
            double hd = now_us();
            unsigned observed[2];
            CHECK(cudaMemcpy(observed, out, sizeof observed, cudaMemcpyDeviceToHost));
            if (observed[0] != reference(rounds, 3) || observed[1] != reference(6000, 5)) {
                std::cerr << "incorrect output\n";
                return 2;
            }
            if (trial >= 0)
                std::cout << trial << ',' << (fence ? "fence" : "stream") << ',' << lo << ',' << hi
                          << ',' << ha << ',' << hb << ',' << hd << ',' << us(events[0], events[1])
                          << ',' << us(events[0], events[2]) << ',' << us(events[0], events[3])
                          << ',' << us(events[0], events[4]) << '\n';
        }
    }
    CHECK(cudaFree(out));
    for (auto event : events) CHECK(cudaEventDestroy(event));
    CHECK(cudaStreamDestroy(stream));
}
