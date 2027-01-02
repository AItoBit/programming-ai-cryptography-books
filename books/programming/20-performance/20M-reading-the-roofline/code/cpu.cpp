#include "protocol.hpp"
#include <algorithm>
#include <chrono>
#include <iomanip>
#include <iostream>
#include <limits>

static void kernel(const Workload &w, const float *input, float *out) {
    if (w.rounds == 0) {
        std::copy_n(input, w.cells, out);
        return;
    }
    for (std::size_t i = 0; i < w.cells; ++i) {
        float x = input[i];
        for (int j = 0; j < w.rounds; ++j) x = std::fma(x, 0.5f, 0.25f);
        out[i] = x;
    }
}

int main() {
    const auto small = make_input(4);
    auto changed = small;
    changed[2] += 1.0f;
    if (agrees(small, changed, 0)) return 1;
    changed[2] = std::numeric_limits<float>::quiet_NaN();
    if (agrees(small, changed, 2)) return 1;

    using Clock = std::chrono::steady_clock;
    std::cout << "backend,workload,cells,rounds,trial,elapsed_ns\n";
    for (const auto &w : workloads) {
        const auto input = make_input(w.cells);
        std::vector<float> out(w.cells);
        kernel(w, input.data(), out.data());
        if (!agrees(input, out, w.rounds)) return 1;
        for (int i = 1; i <= samples; ++i) {
            const auto begin = Clock::now();
            __asm__ __volatile__("" : : "g"(input.data()) : "memory");
            kernel(w, input.data(), out.data());
            __asm__ __volatile__("" : : "g"(out.data()) : "memory");
            const auto end = Clock::now();
            if (!agrees(input, out, w.rounds)) return 1;
            const auto ns = std::chrono::duration_cast<std::chrono::nanoseconds>(end - begin);
            if (ns.count() <= 0) return 1;
            std::cout << "cpu," << w.name << ',' << w.cells << ',' << w.rounds << ','
                      << i << ',' << ns.count() << '\n';
        }
    }
}
