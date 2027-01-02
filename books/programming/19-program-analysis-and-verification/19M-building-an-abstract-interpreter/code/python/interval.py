"""Interval transfers and an independent bounded path enumerator."""

from dataclasses import dataclass
from itertools import product
import re
import sys


@dataclass(frozen=True)
class Program:
    name: str
    seed: int
    steps: int
    left: int
    right: int
    target: int


def parse(line):
    fields = line.removesuffix("\n").split("\t")
    if len(fields) != 6 or not re.fullmatch(r"[A-Za-z0-9_-]+", fields[0]):
        raise ValueError("expected a name and five tab-separated decimal integers")
    if any(not re.fullmatch(r"-?[0-9]{1,7}", field) for field in fields[1:]):
        raise ValueError("expected a bounded decimal integer")
    name = fields[0]
    seed, steps, left, right, target = map(int, fields[1:])
    if any(abs(value) > 1_000_000 for value in (seed, steps, left, right, target)):
        raise ValueError("literal outside the supported range")
    if not 0 <= steps <= 12:
        raise ValueError("step count must be in 0..12")
    if left > right:
        raise ValueError("deltas must be ordered")
    return Program(name, seed, steps, left, right, target)


def analyze(program):
    low = high = program.seed
    for _ in range(program.steps):
        low += program.left
        high += program.right
    return low, high


def concrete(program):
    return {
        program.seed + sum(choices)
        for choices in product((program.left, program.right), repeat=program.steps)
    }


def row(program):
    low, high = analyze(program)
    reached = concrete(program)
    alarm = low <= program.target <= high
    known_parity = program.left % 2 == program.right % 2 == 0
    refined_alarm = alarm and (not known_parity or program.seed % 2 == program.target % 2)
    violation = program.target in reached
    marks = (str(flag).lower() for flag in (alarm, refined_alarm, violation))
    return "\t".join((
        program.name, str(low), str(high), *marks, ",".join(map(str, sorted(reached)))
    ))


def main():
    try:
        for octets in sys.stdin.buffer:
            print(row(parse(octets.decode("ascii"))))
    except ValueError as error:
        print(f"invalid input: {error}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
