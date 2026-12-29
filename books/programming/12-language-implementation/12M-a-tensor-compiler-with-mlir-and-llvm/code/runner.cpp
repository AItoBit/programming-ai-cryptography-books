#include <array>
#include <cstddef>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <vector>

using I64 = std::int64_t;
constexpr I64 max_dimension = 128;
constexpr I64 max_entry = 1'000'000;

// Ranked strided memref descriptor for the emitted 64-bit C wrapper.
template <std::size_t Rank>
struct MemRef {
    I64* allocated;
    I64* aligned;
    I64 offset;
    std::array<I64, Rank> sizes;
    std::array<I64, Rank> strides;
};

using Matrix = MemRef<2>;
using Vector = MemRef<1>;
using Kernel = void (*)(Matrix*, Matrix*, Vector*, Matrix*);
extern "C" void _mlir_ciface_baseline(Matrix*, Matrix*, Vector*, Matrix*);
extern "C" void _mlir_ciface_tiled(Matrix*, Matrix*, Vector*, Matrix*);
extern "C" void _mlir_ciface_fused(Matrix*, Matrix*, Vector*, Matrix*);

Matrix matrix(std::vector<I64>& storage, I64 rows, I64 columns) {
    return {storage.data(), storage.data(), 0, {rows, columns}, {columns, 1}};
}

std::vector<I64> values(std::istream& input, I64 count) {
    std::vector<I64> result(static_cast<std::size_t>(count));
    for (auto& entry : result) {
        if (!(input >> entry) || entry < -max_entry || entry > max_entry)
            throw std::runtime_error("missing or out-of-range entry");
    }
    return result;
}

void run(std::istream& input, std::ostream& output) {
    I64 m, ka, kb, n, bias_count;
    if (!(input >> m >> ka >> kb >> n >> bias_count))
        throw std::runtime_error("expected m, kA, kB, n and bias length");
    for (I64 extent : {m, ka, kb, n, bias_count}) {
        if (extent < 1 || extent > max_dimension)
            throw std::runtime_error("extent outside [1, 128]");
    }
    if (ka != kb)
        throw std::runtime_error("incompatible inner dimensions");
    if (bias_count != n)
        throw std::runtime_error("bias length differs from output width");
    auto a_data = values(input, m * ka);
    auto b_data = values(input, kb * n);
    auto bias_data = values(input, n);
    auto a = matrix(a_data, m, ka);
    auto b = matrix(b_data, kb, n);
    Vector bias{bias_data.data(), bias_data.data(), 0, {n}, {1}};
    for (auto kernel : {Kernel(_mlir_ciface_baseline), Kernel(_mlir_ciface_tiled),
                        Kernel(_mlir_ciface_fused)}) {
        std::vector<I64> storage(static_cast<std::size_t>(m * n), -42);
        auto dst = matrix(storage, m, n);
        kernel(&a, &b, &bias, &dst);
        for (std::size_t i = 0; i < storage.size(); ++i)
            output << (i == 0 ? "" : " ") << storage[i];
        output << '\n';
    }
}

int main() {
    // A stream of records executes the same three linked kernels with new data.
    while (std::cin >> std::ws && std::cin.peek() != std::char_traits<char>::eof()) {
        try {
            run(std::cin, std::cout);
        } catch (const std::exception& error) {
            std::cerr << "Rejected: " << error.what() << '\n';
            return 2;
        }
    }
}
