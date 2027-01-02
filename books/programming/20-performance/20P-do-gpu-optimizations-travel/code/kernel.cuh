#pragma once

template<int Threads, int Unroll>
__global__ void row_sum(const float* input, float* output, int width) {
    const int row = blockIdx.x;
    const int lane = threadIdx.x;
    __shared__ float partial[Threads];
    float total = 0.0f;
    for (int base = lane; base < width; base += Threads * Unroll) {
        #pragma unroll
        for (int i = 0; i < Unroll; ++i) {
            int col = base + i * Threads;
            if (col < width)
                total += input[row * width + col];
        }
    }
    partial[lane] = total;
    __syncthreads();
    for (int n = Threads / 2; n > 0; n /= 2) {
        if (lane < n)
            partial[lane] += partial[lane + n];
        __syncthreads();
    }
    if (lane == 0)
        output[row] = partial[0];
}
