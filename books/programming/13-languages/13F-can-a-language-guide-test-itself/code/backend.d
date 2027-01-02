import std.conv : to;
string ratio(int a, int b, int mode) {
    if (b == 0) return mode == 2 ? "0" : "undefined";
    int x = a < 0 ? -a : a;
    int y = b < 0 ? -b : b;
    int q = x / y;
    bool opposite = (a < 0) != (b < 0);
    if (opposite && mode == 1 && x % y != 0) ++q;
    return to!string(opposite ? -q : q);
}
