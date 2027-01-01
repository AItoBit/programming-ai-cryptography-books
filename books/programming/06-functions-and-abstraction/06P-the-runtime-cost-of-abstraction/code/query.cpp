#include <charconv>
#include <chrono>
#include <cstdint>
#include <iostream>
#include <numeric>
#include <ranges>
#include <span>
#include <stdexcept>
#include <string_view>
#include <vector>

using Value = std::uint64_t;
using Transform = Value (*)(Value);

Value transform(Value x) { return 3 * x + 1; }

[[gnu::noinline]] Value direct(std::span<const Value> xs, Value threshold) {
    Value total = 0;
    for (auto x : xs) {
        if (x < threshold) total += transform(x);
    }
    return total;
}

[[gnu::noinline]] Value pipeline(std::span<const Value> xs, Value threshold) {
    auto values = xs | std::views::filter([threshold](Value x) { return x < threshold; })
                     | std::views::transform([](Value x) { return transform(x); });
    return std::accumulate(values.begin(), values.end(), Value{0});
}

[[gnu::noinline]] Value callback(std::span<const Value> xs, Value threshold, Transform f) {
    Value total = 0;
    for (auto x : xs) {
        if (x < threshold) total += f(x);
    }
    return total;
}

[[gnu::noinline]] Value sum_buffer(std::span<const Value> xs) {
    return std::accumulate(xs.begin(), xs.end(), Value{0});
}

[[gnu::noinline]] Value gather(std::span<const Value> xs, Value threshold,
                              std::vector<Value>& output) {
    output.clear();
    for (auto x : xs) {
        if (x < threshold) output.push_back(transform(x));
    }
    return sum_buffer(output);
}

Value parse(std::string_view argument) {
    Value result = 0;
    const auto [end, error] = std::from_chars(argument.data(), argument.data() + argument.size(), result);
    if (error != std::errc{} || end != argument.data() + argument.size()) {
        throw std::invalid_argument("bad integer");
    }
    return result;
}

int main(int argc, char** argv) {
    try {
        if (argc != 6) throw std::invalid_argument("usage: query METHOD COUNT THRESHOLD SEED SAMPLES");
        const std::string_view method = argv[1];
        const auto n = parse(argv[2]), threshold = parse(argv[3]), samples = parse(argv[5]);
        auto state = parse(argv[4]);
        if (n > 2'000'000 || threshold > 4096 || state > 0xffff'ffff ||
            samples == 0 || samples > 100 ||
            (method != "direct" && method != "pipeline" && method != "callback" &&
             method != "fresh" && method != "reuse")) {
            throw std::invalid_argument("argument outside supported bounds");
        }
        std::vector<Value> input;
        input.reserve(n);
        for (Value i = 0; i < n; ++i) {
            state = (1'664'525 * state + 1'013'904'223) & 0xffff'ffff;
            input.push_back((state >> 12) & 4095);
        }
        std::vector<Value> reuse;
        if (method == "reuse") {
            reuse.resize(n);
            asm volatile("" : : "g"(reuse.data()) : "memory");
        }
        Transform volatile requested = transform;
        const auto f = requested;
        for (Value i = 0; i < samples + 2; ++i) {
            asm volatile("" : : "g"(input.data()) : "memory");
            const auto start = std::chrono::steady_clock::now();
            Value result = 0;
            if (method == "direct") result = direct(input, threshold);
            else if (method == "pipeline") result = pipeline(input, threshold);
            else if (method == "callback") result = callback(input, threshold, f);
            else if (method == "reuse") result = gather(input, threshold, reuse);
            else {
                std::vector<Value> scratch;
                scratch.reserve(n);
                result = gather(input, threshold, scratch);
            }
            asm volatile("" : : "g"(result) : "memory");
            const auto elapsed = std::chrono::steady_clock::now() - start;
            if (i >= 2) {
                std::cout << i - 2 << ',' <<
                    std::chrono::duration_cast<std::chrono::nanoseconds>(elapsed).count()
                    << ',' << result << '\n';
            }
        }
        return 0;
    } catch (const std::invalid_argument& error) {
        std::cerr << error.what() << '\n';
        return 2;
    }
}
