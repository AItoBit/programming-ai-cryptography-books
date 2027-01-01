#pragma once
#include <array>
#include <cstdint>
#include <stdexcept>
#include <string>
#include <vector>

struct Request { int id; unsigned batch; };
struct Workload { std::string name; std::vector<Request> trace; };
constexpr std::array<unsigned, 4> widths{4096, 8192, 16385, 32769};

inline void validate(const Workload& work) {
    if (work.trace.empty() || work.trace.size() > 256)
        throw std::invalid_argument("trace requires 1 to 256 requests");
    for (const auto& r : work.trace)
        if (r.id < 0 || r.id >= int(widths.size()) || r.batch < 1 || r.batch > 64)
            throw std::invalid_argument("invalid tensor ID or batch size");
}

inline int prediction(const std::vector<Request>& trace, unsigned i, bool prefetch) {
    if (!prefetch || i < 2) return -1;
    const int current=trace[i].id, prior=trace[i-1].id;
    return current==trace[i-2].id && current!=prior ? prior : -1;
}

inline std::vector<Workload> workloads() {
    Workload repeating{"repeating", {}}, shifted{"shifted", {}}, scan{"scan", {}};
    const std::array<unsigned, 8> batch{1,4,16,64,2,8,32,3};
    const std::array<int, 8> adversarial{0,1,0,2,0,1,0,3};
    for (unsigned i=0; i<64; ++i) {
        repeating.trace.push_back({int(i%2),batch[i%8]});
        shifted.trace.push_back({adversarial[i%8],batch[i%8]});
        scan.trace.push_back({int(i%4),batch[i%8]});
    }
    return {repeating,shifted,scan};
}
