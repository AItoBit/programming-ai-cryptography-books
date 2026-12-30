#pragma once
#include <cstdint>
#ifdef __CUDACC__
#define TILE_HD __host__ __device__
#else
#define TILE_HD
#endif

// The caller supplies counts from the checked certificate. Each allocation
// must match its claim. No aliasing, strides or subviews are supported.
template<bool Mask>
TILE_HD inline bool access_cell(std::uint64_t rows, std::uint64_t cols,
                                unsigned by, unsigned bx, unsigned y, unsigned x,
                                std::uint64_t& offset) {
    const std::uint64_t r = 8ULL * by + y;
    const std::uint64_t c = 16ULL * bx + x;
    if constexpr (Mask) {
        if (r >= rows || c >= cols) return false;
    }
    offset = r * cols + c;
    return true;
}
#undef TILE_HD
