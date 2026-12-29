#include "tile.cuh"

#include <cassert>
#include <iostream>
#include <vector>

// Simulate the three phases of one block with separate sequential loops.
void compare_phases(int m, int k, int n) {
    constexpr int width = 4;
    std::vector<int> a(m * k), b(k * n), result(m * n);
    for (int i = 0; i < m * k; ++i) a[i] = i % 11 - 5;
    for (int j = 0; j < k * n; ++j) b[j] = 3 - j % 7;
    for (int row = 0; row < blocks_for(m, width) * width; row += width) {
        for (int col = 0; col < blocks_for(n, width) * width; col += width) {
            int sums[width][width]{};
            for (int start = 0; start < k; start += width) {
                int left[width][width], right[width][width];
                for (int y = 0; y < width; ++y) {
                    for (int x = 0; x < width; ++x) {
                        left[y][x] = load_or_zero(a.data(), m, k, row + y, start + x);
                        right[y][x] = load_or_zero(b.data(), k, n, start + y, col + x);
                    }
                }
                for (int y = 0; y < width; ++y) {
                    for (int x = 0; x < width; ++x) {
                        for (int p = 0; p < width; ++p) sums[y][x] += left[y][p] * right[p][x];
                    }
                }
            }
            for (int y = 0; y < width; ++y) {
                for (int x = 0; x < width; ++x) {
                    if (inside(row + y, col + x, m, n)) {
                        result[(row + y) * n + col + x] = sums[y][x];
                    }
                }
            }
        }
    }

    for (int i = 0; i < m; ++i) {
        for (int j = 0; j < n; ++j) {
            int expected = 0;
            for (int p = 0; p < k; ++p) expected += a[i * k + p] * b[p * n + j];
            assert(result[i * n + j] == expected);
        }
    }
}

int main() {
    assert(blocks_for(17, 16) == 2);
    assert(blocks_for(32, 16) == 2);
    const int row[]{7, 9, 11};
    assert(load_or_zero(row, 1, 3, 0, 2) == 11);
    assert(load_or_zero(row, 1, 3, 0, 3) == 0);
    for (int m = 1; m <= 9; ++m) {
        for (int k = 1; k <= 9; ++k) {
            for (int n = 1; n <= 9; ++n) compare_phases(m, k, n);
        }
    }
    std::cout << "729 host tile simulations agree with the reference.\n";
}
