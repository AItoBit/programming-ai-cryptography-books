#pragma once
#include <cstdint>
#ifdef __CUDACC__
#define HOST_DEVICE __host__ __device__
#else
#define HOST_DEVICE
#endif
HOST_DEVICE inline std::uint32_t stage(std::uint32_t x, unsigned j) {
    return (x + 3u + j) ^ (9u + 2u * j);
}
inline double staged_us(unsigned n, unsigned k, double launch, double bw) {
    return k * launch + (8.0 * n * k) / bw;
}
inline double fused_us(unsigned n, double launch, double bw, double extra) {
    return launch + (8.0 * n) / bw + extra * n;
}
#undef HOST_DEVICE
