#include <chrono>
#include <fstream>
#include <iostream>
#include <regex>
#include <stdexcept>
#include <string>
#include <vector>

using Lines = std::vector<std::string>;

Lines read_lines(const std::string &path) {
    std::ifstream stream(path);
    if (!stream) throw std::runtime_error("cannot read " + path);
    Lines lines;
    for (std::string line; std::getline(stream, line);) {
        const auto first = line.find_first_not_of(" \t\r");
        if (first != std::string::npos) {
            const auto last = line.find_last_not_of(" \t\r");
            lines.push_back(line.substr(first, last - first + 1));
        }
    }
    return lines;
}

bool unit_function(const Lines &rows) {
    return rows.size() >= 5 && rows[0] == "module {" &&
           rows[1] == "func.func @kernel(%arg0: i8) -> i8 {" &&
           rows[rows.size() - 2] == "}" && rows.back() == "}";
}

bool verify(const std::string &proposal, const std::string &before, const std::string &after) {
    const bool is_add = proposal == "add-right-zero";
    if (!is_add && proposal != "mul-right-one") return false;
    const auto src = read_lines(before);
    const auto dst = read_lines(after);
    if (!unit_function(src) || !unit_function(dst) || src.size() != 7 ||
        dst.size() != 5 || dst[2] != "return %arg0 : i8") return false;

    static const std::regex constant(R"((%[a-zA-Z0-9_]+) = arith\.constant ([01]) : i8)");
    static const std::regex binary(
        R"((%[a-zA-Z0-9_]+) = arith\.(addi|muli) %arg0, (%[a-zA-Z0-9_]+) : i8)");
    std::smatch literal;
    std::smatch op;
    if (!std::regex_match(src[2], literal, constant) || !std::regex_match(src[3], op, binary)) {
        return false;
    }
    const std::string lhs = op[1];
    const std::string rhs = op[3];
    const std::string defined = literal[1];
    return lhs != "%arg0" && defined != "%arg0" && lhs != defined &&
           src[4] == "return " + lhs + " : i8" && rhs == defined &&
           op[2] == (is_add ? "addi" : "muli") &&
           literal[2] == (is_add ? "0" : "1");
}

bool run_batch(const std::string &path) {
    std::ifstream input(path);
    if (!input) return false;
    std::string proposal, before, after;
    std::size_t count = 0;
    while (input >> proposal) {
        if (!(input >> before >> after) || !verify(proposal, before, after)) return false;
        ++count;
    }
    return count > 0 && input.eof();
}

int main(int argc, char **argv) {
    try {
        if (argc == 4) return verify(argv[1], argv[2], argv[3]) ? 0 : 2;
        if (argc != 3 || std::string(argv[1]) != "--batch") return 64;
        using Clock = std::chrono::steady_clock;
        const auto start = Clock::now();
        if (!run_batch(argv[2])) return 2;
        const auto elapsed = Clock::now() - start;
        std::cout << std::chrono::duration_cast<std::chrono::nanoseconds>(elapsed).count() << '\n';
        return 0;
    } catch (const std::exception &error) {
        std::cerr << error.what() << '\n';
        return 2;
    }
}
