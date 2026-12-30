#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <cuda_runtime.h>

constexpr int D = 4, PAGE = 2;

void check(cudaError_t status) {
    if (status != cudaSuccess) {
        std::fprintf(stderr, "%s\n", cudaGetErrorString(status));
        std::exit(2);
    }
}

__global__ void attend(const double* q, const double* key, const double* value,
                       const int* table, int tokens, double* output) {
    if (threadIdx.x != 0) return;
    double max_score = -INFINITY;
    for (int p = 0; p < tokens; ++p) {
        const int offset = (table[p / PAGE] * PAGE + p % PAGE) * D;
        double s = 0;
        for (int j = 0; j < D; ++j) s += q[j] * key[offset + j];
        max_score = fmax(max_score, s * 0.5);
    }
    double sum = 0, result[D] = {};
    for (int p = 0; p < tokens; ++p) {
        const int offset = (table[p / PAGE] * PAGE + p % PAGE) * D;
        double s = 0;
        for (int j = 0; j < D; ++j) s += q[j] * key[offset + j];
        const double w = exp(s * 0.5 - max_score);
        sum += w;
        for (int j = 0; j < D; ++j) result[j] += w * value[offset + j];
    }
    for (int j = 0; j < D; ++j) output[j] = result[j] / sum;
}

template<class T> T* copy_to_device(const T* data, size_t count) {
    T* result;
    check(cudaMalloc(&result, count * sizeof(T)));
    check(cudaMemcpy(result, data, count * sizeof(T), cudaMemcpyHostToDevice));
    return result;
}

int main() {
    int tokens, pages, blocks;
    if (std::scanf("%d %d %d", &tokens, &pages, &blocks) != 3 ||
        tokens < 1 || tokens > 128 || pages < 1 || pages > 128 ||
        blocks != (tokens + PAGE - 1) / PAGE) return 1;
    std::vector<int> table(blocks), seen(pages, 0);
    for (int& value : table) {
        if (std::scanf("%d", &value) != 1 || value < 0 || value >= pages || seen[value]++) return 1;
    }
    std::array<double, D> q, expected, actual;
    std::vector<double> keys(pages * PAGE * D), values(keys.size());
    for (auto* group : {&q, &expected}) group->fill(0.0);
    auto read = [](auto& row) {
        for (double& v : row) {
            if (std::scanf("%lf", &v) != 1 || !std::isfinite(v)) return false;
        }
        return true;
    };
    if (!(read(q) && read(keys) && read(values) && read(expected))) return 1;
    auto *dq = copy_to_device(q.data(), D), *dk = copy_to_device(keys.data(), keys.size());
    auto *dv = copy_to_device(values.data(), values.size());
    auto* dt = copy_to_device(table.data(), table.size());
    double* dout;
    check(cudaMalloc(&dout, D * sizeof(double)));
    attend<<<1, 1>>>(dq, dk, dv, dt, tokens, dout);
    check(cudaGetLastError());
    check(cudaMemcpy(actual.data(), dout, D * sizeof(double), cudaMemcpyDeviceToHost));
    double max_error = 0;
    for (int j = 0; j < D; ++j) {
        if (!std::isfinite(actual[j])) return 3;
        max_error = std::fmax(max_error, std::abs(actual[j] - expected[j]));
    }
    for (auto* p : {dq, dk, dv, dout}) check(cudaFree(p));
    check(cudaFree(dt));
    std::printf("GPU attention output max absolute error %.17g\n", max_error);
    return max_error <= 1e-10 ? 0 : 3;
}
