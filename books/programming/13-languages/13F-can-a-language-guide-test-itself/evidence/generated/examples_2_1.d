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

import std.stdio : writeln;
void main() {
  writeln("positive", "\t", ratio(7, 3, 2));
  writeln("negative", "\t", ratio(-7, 3, 2));
  writeln("negative-divisor", "\t", ratio(7, -3, 2));
  writeln("two-negatives", "\t", ratio(-7, -3, 2));
  writeln("exact", "\t", ratio(-6, 3, 2));
  writeln("zero-numerator", "\t", ratio(0, 3, 2));
  writeln("zero-divisor", "\t", ratio(1, 0, 2));
  writeln("int-bound", "\t", ratio(-10000, 7, 2));
}
