"""Independent rational oracle, explicit lab solutions, and rejected inputs."""
import argparse
import csv
from fractions import Fraction
import io
from itertools import groupby
import math
import os
from pathlib import Path
import struct
import subprocess
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parents[1]
METHODS = ("forward", "reverse", "pairwise", "neumaier")


def readfloat(raw):
    return struct.unpack(">d", bytes.fromhex(raw))[0]


def references(path):
    cases = {}
    lines = [line.split() for line in path.read_text().splitlines()]
    for name, group in groupby(lines, key=lambda x: x[0]):
        pairs = [(readfloat(x), readfloat(y)) for _, x, y in group]
        assert name not in cases, name
        cases[name] = (sum(Fraction(x)*Fraction(y) for x, y in pairs),
                       sum(Fraction(x*y) for x, y in pairs))
    return cases


def verify(matrix, cases):
    rows = list(csv.DictReader(io.StringIO(matrix.decode())))
    assert [(r["case"], r["method"]) for r in rows] == [
        (name, method) for name in cases for method in METHODS
    ]
    table = {}
    for row in rows:
        name, method = row["case"], row["method"]
        actual = readfloat(row["result_bits"])
        exact, exact_rounded = cases[name]
        assert Fraction(row["exact_dot"]) == exact, (name, method)
        assert Fraction(row["exact_sum_of_rounded_products"]) == exact_rounded, (name, method)
        assert Fraction(row["absolute_error"]) == abs(Fraction(actual) - exact), (name, method)
        table[name, method] = actual

    expected = {
        "singleton": (1.5, 1.5, 1.5, 1.5),
        "swallowed": (0, 1, 1, 1),
        "rearranged": (1, 1, 1, 1),
        "four-block": (1, 2, 1, 2),
        "zero-reference": (-1, 1, 0, 0),
        "product-tie": (0, 0, 0, 0),
        "subnormal": (math.ldexp(1., -1074),)*4,
        "product-underflow": (0, 0, 0, 0),
        "wide-64": (0, 62, 61, 62),
        "all-zero": (0, 0, 0, 0),
    }
    for name, values in expected.items():
        assert tuple(table[name, method] for method in METHODS) == values, name
    assert cases["product-tie"] == (-Fraction(1, 2**54), 0)
    assert cases["product-underflow"] == (Fraction(1, 2**2148), 0)
    for name in (n for n in cases if n.startswith("pow-")):
        _, exponent, sign = name.split("-")
        exact = 1 if sign == "positive" else -1
        assert cases[name] == (exact, exact)
        assert table[name, "forward"] == (exact if int(exponent) < 53 else 0)
        for method in ("reverse", "pairwise"):
            assert table[name, method] == (exact if int(exponent) <= 53 else 0), (name, method)
        assert table[name, "neumaier"] == exact
    return len(rows)


def rejected(commands):
    invalid = {
        "empty": "",
        "short-word": "x 1 3ff0000000000000\n",
        "missing-delimiter": "x 3ff00000000000003ff0000000000000\n",
        "infinity": "x 7ff0000000000000 3ff0000000000000\n",
        "nan": "x 7ff8000000000000 3ff0000000000000\n",
        "extra-column": "x 3ff0000000000000 3ff0000000000000 x\n",
        "sixty-five-terms": "x 3ff0000000000000 3ff0000000000000\n"*65,
        "overflows-product": "x 7fefffffffffffff 4000000000000000\n",
        "overflows-total": "x 7fefffffffffffff 3ff0000000000000\n"*2,
    }
    with TemporaryDirectory(prefix="01m-negative-") as temp:
        for name, data in invalid.items():
            file = Path(temp)/name
            file.write_text(data)
            for cmd in commands:
                result = subprocess.run([*cmd, str(file)], stdout=subprocess.PIPE,
                                        stderr=subprocess.PIPE, env={**os.environ,"JULIA_NUM_THREADS":"1"},
                                        timeout=30)
                assert result.returncode == 1 and len(result.stdout.splitlines()) <= 1, (name, cmd, result)
    return len(invalid)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--c", type=Path, required=True)
    cli.add_argument("--julia", type=Path, required=True)
    opts = cli.parse_args()
    fixture = ROOT/"data"/"cases.txt"
    cmds = ([str(opts.c.resolve())], [str(opts.julia.resolve()), "--startup-file=no", str(ROOT/"code"/"dot.jl")])
    outputs = [subprocess.check_output([*cmd, str(fixture)],
                                       env={**os.environ,"JULIA_NUM_THREADS":"1"},timeout=30) for cmd in cmds]
    assert outputs[0] == outputs[1], "cross-language result differs"
    case_count = verify(outputs[0], references(fixture))
    reject_count = rejected(cmds)
    print(f"{case_count} C/Julia rows match byte for byte and agree with the independent rational oracle.")
    print(f"{reject_count} negative inputs were rejected in both implementations.")


if __name__ == "__main__":
    main()
