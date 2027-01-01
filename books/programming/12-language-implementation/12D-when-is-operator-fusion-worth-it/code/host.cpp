#include "chain.hpp"
#include <algorithm>
#include <array>
#include <cassert>
#include <chrono>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>

using Word = std::uint32_t;
using Clock = std::chrono::steady_clock;
extern "C" Word mlir_staged2(Word);
extern "C" Word mlir_fused2(Word);

static Word oracle(Word x, unsigned k) {
    for (unsigned j = 0; j < k; ++j) {
        const auto sum = (std::uint64_t(x) + 3 + j) % (1ull << 32);
        x = static_cast<Word>(sum ^ (9 + 2 * j));
    }
    return x;
}

static std::pair<double, Word> measure(const std::vector<Word>& input,
    std::vector<Word>& a, std::vector<Word>& z, unsigned k, bool fused) {
    const auto t = Clock::now();
    if (fused) {
        for (std::size_t i = 0; i < input.size(); ++i) {
            Word x = input[i];
            for (unsigned j = 0; j < k; ++j) x = stage(x, j);
            z[i] = x;
        }
    } else {
        const auto* src = &input;
        auto* dst = &a;
        for (unsigned j = 0; j < k; ++j) {
            for (std::size_t i = 0; i < input.size(); ++i) (*dst)[i] = stage((*src)[i], j);
            src = dst;
            dst = dst == &a ? &z : &a;
        }
        if (src != &z) a.swap(z);
    }
    const auto dt = std::chrono::duration<double, std::micro>(Clock::now() - t).count();
    for (std::size_t i = 0; i < input.size(); ++i) assert(z[i] == oracle(input[i], k));
    return {dt, z.back()};
}

int main(int argc, char** argv) {
    if (argc != 3) return 2;
    std::ifstream cases(argv[1]);
    std::ofstream output(argv[2]);
    assert(cases && output);
    for (Word x : {0u, 1u, 21u, 0x7fffffffu, 0xfffffffeu, 0xffffffffu}) {
        assert(mlir_staged2(x) == oracle(x, 2));
        assert(mlir_fused2(x) == oracle(x, 2));
    }
    assert(oracle(1, 2) == 26);
    assert(staged_us(1, 1, 4, 320000) == fused_us(1, 4, 320000, 0));
    assert(fused_us(129, 4, 320000, 0) < staged_us(129, 4, 4, 320000));
    assert(fused_us(1000000, 4, 320000, 1) > staged_us(1000000, 4, 4, 320000));
    output << "label,words,stages,sample,first,staged_us,fused_us,last\n";
    std::string label;
    unsigned n, k, count = 0;
    while (cases >> label >> n >> k) {
        if (n == 0 || n > (1u << 21) || k == 0 || k > 32) return 3;
        std::vector<Word> input(n), a(n), z(n);
        for (unsigned i = 0; i < n; ++i) input[i] = i * 0x9e3779b9u;
        measure(input, a, z, k, false);
        measure(input, a, z, k, true);
        unsigned wins = 0;
        for (int i = 0; i < 9; ++i) {
            std::pair<double, Word> staged, fused;
            if (i % 2 == 0) {
                staged = measure(input, a, z, k, false);
                fused = measure(input, a, z, k, true);
            } else {
                fused = measure(input, a, z, k, true);
                staged = measure(input, a, z, k, false);
            }
            assert(staged.second == fused.second);
            wins += fused.first < staged.first;
            output << label << ',' << n << ',' << k << ',' << i << ','
                   << (i % 2 ? "fused" : "staged") << ',' << staged.first << ','
                   << fused.first << ',' << fused.second << '\n';
        }
        std::cout << "CPU " << label << ' ' << n << ' ' << k
                  << ": fused faster in " << wins << "/9 ordered pairs\n";
        ++count;
    }
    assert(cases.eof() && count == 5);
    std::cout << "MLIR lowered machine code: 12 exact comparisons including wraparound\n";
}
