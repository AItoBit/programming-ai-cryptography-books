#include <algorithm>
#include <cassert>
#include <cstddef>
#include <cstdint>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <vector>

using Scalar = std::int64_t;
using Buffer = std::vector<Scalar>;

std::size_t elements(std::size_t rows, std::size_t columns) {
    if (rows == 0 || columns == 0 || rows > std::numeric_limits<std::size_t>::max() / columns) {
        throw std::invalid_argument("invalid matrix dimensions");
    }
    return rows * columns;
}

// Caller must keep products and intermediate sums within the signed 64-bit range.
Buffer multiply(const Buffer& a, const Buffer& b, std::size_t m, std::size_t k,
                std::size_t n, std::size_t tile) {
    if (tile == 0 || a.size() != elements(m, k) || b.size() != elements(k, n)) {
        throw std::invalid_argument("invalid tile width or buffer size");
    }
    Buffer result(elements(m, n), 0);
    for (std::size_t ii = 0; ii < m;) {
        const auto i_end = ii + std::min(tile, m - ii);
        for (std::size_t jj = 0; jj < n;) {
            const auto j_end = jj + std::min(tile, n - jj);
            for (std::size_t kk = 0; kk < k;) {
                const auto k_end = kk + std::min(tile, k - kk);
                for (auto i = ii; i < i_end; ++i) {
                    for (auto p = kk; p < k_end; ++p) {
                        const auto value = a[i * k + p];
                        for (auto j = jj; j < j_end; ++j) {
                            result[i * n + j] += value * b[p * n + j];
                        }
                    }
                }
                kk = k_end;
            }
            jj = j_end;
        }
        ii = i_end;
    }
    return result;
}

// Exercise 2.1 uses a rectangular matrix whose stride differs from its height.
void check_stride() {
    const Buffer matrix{7, 8, 9, 10, 11, 12, 13, 14};
    assert(matrix[1 * 4 + 2] == 13);
}

// Exercise 2.2 uses an independent i-j-p reference.
void compare_shapes() {
    for (std::size_t m = 1; m <= 5; ++m) {
        for (std::size_t k = 1; k <= 5; ++k) {
            for (std::size_t n = 1; n <= 5; ++n) {
                Buffer a(m * k), b(k * n), expected(m * n, 0);
                for (std::size_t i = 0; i < a.size(); ++i) a[i] = Scalar(i % 7) - 3;
                for (std::size_t j = 0; j < b.size(); ++j) b[j] = 2 - Scalar(j % 5);
                for (std::size_t i = 0; i < m; ++i) {
                    for (std::size_t j = 0; j < n; ++j) {
                        for (std::size_t p = 0; p < k; ++p) {
                            expected[i * n + j] += a[i * k + p] * b[p * n + j];
                        }
                    }
                }
                for (std::size_t tile : {1, 2, 3, 8}) {
                    assert(multiply(a, b, m, k, n, tile) == expected);
                }
            }
        }
    }
}

// Exercise 2.3 checks that the largest representable tile remains safe.
void check_oversized_tile() {
    const auto tile = std::numeric_limits<std::size_t>::max();
    const Buffer expected{58, 64, 139, 154};
    assert(multiply({1, 2, 3, 4, 5, 6}, {7, 8, 9, 10, 11, 12}, 2, 3, 2, tile) == expected);
    bool rejected = false;
    try {
        (void)multiply({1}, {1}, 1, 1, 1, 0);
    } catch (const std::invalid_argument&) {
        rejected = true;
    }
    assert(rejected);
}

int main() {
    check_stride();
    compare_shapes();
    check_oversized_tile();
    std::cout << "Passed 500 shape/tile comparisons and stride and boundary checks.\n";
}
