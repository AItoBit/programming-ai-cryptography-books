#include <cstdint>
#include <iostream>
#include <limits>

int main() {
    constexpr std::uint64_t worst = 2'000'000ULL * (3 * 4095 + 1);
    static_assert(worst == 24'572'000'000ULL);
    static_assert(worst > std::numeric_limits<std::uint32_t>::max());
    std::cout << worst << '\n';
}
