#pragma once
#include <cmath>
#include <cstddef>
#include <stdexcept>
#include <string>
#include <vector>

struct Workload {
    const char *name;
    std::size_t cells;
    int rounds;
};

inline constexpr int samples = 5;
inline constexpr Workload workloads[] = {
    {"copy", 4194304, 0},
    {"compute", 262144, 128},
    {"mixed", 1048576, 8},
    {"edge", 4097, 3},
};

inline std::vector<float> make_input(std::size_t cells) {
    std::vector<float> input(cells);
    for (std::size_t i = 0; i < cells; ++i)
        input[i] = static_cast<float>(1 + i % 29) / 32.0f;
    return input;
}

inline bool agrees(const std::vector<float> &input, const std::vector<float> &result, int rounds) {
    if (input.size() != result.size()) return false;
    for (std::size_t i = 0; i < input.size(); ++i) {
        double expected = input[i];
        for (int j = 0; j < rounds; ++j) expected = 0.5 * expected + 0.25;
        const double error = std::abs(static_cast<double>(result[i]) - expected);
        if (!std::isfinite(result[i]) || error > (rounds == 0 ? 0.0 : 3.0e-7)) return false;
    }
    return true;
}
