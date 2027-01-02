"""The laboratory uses isolated deliberate mutations of the C-to-F path."""
from argparse import ArgumentParser
import csv
from fractions import Fraction
from pathlib import Path

from converter import convert

PROBES = (0, 1, -1, 2, -2, 10, -10)
MUTANTS = ("scale", "offset")


def injected(name, value, source, target):
    correct = convert(value, source, target)
    if (source, target) != ("C", "F"):
        return correct
    if name == "scale":
        return correct + Fraction(value) / 5
    if name == "offset":
        return correct + 1
    raise ValueError(f"unknown mutation {name}")


def observations(name):
    for value in PROBES:
        yield value, convert(value, "C", "F"), injected(name, value, "C", "F")


def first_failure(name):
    return next((row for row in observations(name) if row[1] != row[2]), None)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    with args.output.open("w", newline="") as table:
        out = csv.writer(table)
        out.writerow(["mutation", "probe_rank", "celsius", "expected_f", "observed_f", "matches"])
        for name in MUTANTS:
            for rank, (x, expected, observed) in enumerate(observations(name)):
                out.writerow([name, rank, x, expected, observed, expected == observed])
            print(f"{name} first failure: Celsius {first_failure(name)[0]}, "
                  f"expected {first_failure(name)[1]}, observed {first_failure(name)[2]}")


if __name__ == "__main__":
    main()
