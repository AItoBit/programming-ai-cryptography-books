#include <cassert>
#include <iostream>
#include <stdexcept>
#include <utility>

std::pair<long, long> align(long lower, long upper, long offset) {
    if (lower > upper || offset < 0) throw std::invalid_argument("unalignable interval");
    return {lower + offset, upper + offset};
}

long gap(long end, long start) {
    if (end > start) throw std::invalid_argument("events overlap or are reversed");
    return start - end;
}

int main() {
    assert(align(100, 108, 31) == std::make_pair(131L, 139L));
    assert(gap(31, 55) - gap(31, 36) == 19);
    assert(gap(31, 31) == 0);
    try { (void)align(108, 100, 31); assert(false); } catch (const std::invalid_argument&) {}
    try { (void)gap(55, 31); assert(false); } catch (const std::invalid_argument&) {}
    std::cout << "C++ interval bounds, paired gaps, and malformed inputs checked\n";
}
