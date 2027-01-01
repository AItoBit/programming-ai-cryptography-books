#include <array>
#include <iostream>
#include <string_view>

struct Receipt { std::string_view owner; int value; };

struct Base {
    virtual ~Base() = default;
    virtual int adjust(int x) const { return x; }
    virtual Receipt cost(int x) const { return {"Base", adjust(x) + 1}; }
};

struct Child : Base {
    int adjust(int x) const override { return 2 * x; }
    Receipt cost(int x) const override { return {"Child", adjust(x) + 10}; }
    Receipt parent_cost(int x) const { return Base::cost(x); }
};

struct Leaf final : Child {};
struct Sibling final : Base {};

Receipt dispatch(const Base& receiver, int x) { return receiver.cost(x); }

// A user-owned table for the patch exercise. It has no connection to the
// compiler's object representation and holds only functions of one type.
using Method = Receipt (*)(const Base&, int);
enum class Selector { cost, missing };
struct Table {
    std::array<Method, 2> methods;
    Receipt send(Selector key, const Base& receiver, int input) const {
        auto method = methods.at(static_cast<unsigned>(key));
        return method ? method(receiver, input) : Receipt{"missing", -1};
    }
};

Receipt patch(const Base& receiver, int x) {
    return {"PatchedChild", receiver.adjust(x) + 100};
}

void emit(std::string_view phase, std::string_view label, Receipt receipt) {
    std::cout << phase << ',' << label << ',' << receipt.owner << ',';
    if (receipt.owner == "missing") std::cout << '-';
    else std::cout << receipt.value;
    std::cout << '\n';
}

int main() {
    constexpr int x = 3;
    const Base base;
    const Child child;
    const Leaf leaf;
    const Sibling sibling;
    Table base_table{{dispatch, nullptr}}, child_table = base_table;
    emit("virtual", "base", dispatch(base, x));
    emit("virtual", "child", dispatch(child, x));
    emit("virtual", "leaf", dispatch(leaf, x));
    emit("virtual", "sibling", dispatch(sibling, x));
    emit("parent", "leaf", leaf.parent_cost(x));
    emit("lookup", "leaf", child_table.send(Selector::missing, leaf, x));
    child_table.methods[static_cast<unsigned>(Selector::cost)] = patch;
    emit("replacement", "leaf", child_table.send(Selector::cost, leaf, x));
    emit("replacement", "base", base_table.send(Selector::cost, base, x));
}
