#include "copy.cuh"
#include <cuda_runtime.h>

// Launch with block dimensions (16,8,1) and the approved grid (gx,gy,1).
// The plain specialization requires the unmasked certificate.
template<bool Mask>
__global__ void tile_copy(const float* src, float* dst, std::uint64_t h, std::uint64_t w) {
    std::uint64_t i;
    if (access_cell<Mask>(h,w,blockIdx.y,blockIdx.x,threadIdx.y,threadIdx.x,i))
        dst[i] = src[i];
}

template __global__ void tile_copy<true>(const float*,float*,std::uint64_t,std::uint64_t);
template __global__ void tile_copy<false>(const float*,float*,std::uint64_t,std::uint64_t);
