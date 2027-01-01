"""Emit deterministic binary64 word streams for the two implementations."""
import math
import struct


def raw(value):
    return struct.pack(">d", value).hex()


def fixtures():
    m = float(2**53)
    tiny = math.ldexp(1.0, -1074)
    lists = {
        "singleton": ([3.0], [0.5]),
        "swallowed": ([m, 1.0, -m], [1.0]*3),
        "rearranged": ([m, -m, 1.0], [1.0]*3),
        "four-block": ([m, 1.0, -m, 1.0], [1.0]*4),
        "zero-reference": ([m, 1.0, -m, -1.0], [1.0]*4),
        "product-tie": ([1+2**-27, -1.0], [1-2**-27, 1.0]),
        "subnormal": ([tiny, tiny, -tiny], [1.0]*3),
        "product-underflow": ([tiny], [tiny]),
        "wide-64": ([m, *([1.0]*62), -m], [1.0]*64),
        "all-zero": ([0.0, 0.0], [1.0]*2),
    }
    for exponent in (0, 20, 51, 52, 53, 54, 80, 100, 300, 600, 900, 1023):
        value = math.ldexp(1.0, exponent)
        lists[f"pow-{exponent}-positive"] = ([value, 1.0, -value], [1.0]*3)
        lists[f"pow-{exponent}-negative"] = ([-value, -1.0, value], [1.0]*3)
    return lists


if __name__ == "__main__":
    for name, (xs, ys) in fixtures().items():
        for x, y in zip(xs, ys):
            print(name, raw(x), raw(y))
