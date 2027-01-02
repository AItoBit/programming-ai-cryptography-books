"""Compare both executable implementations and independently check the results."""

from collections import Counter
from itertools import combinations_with_replacement, product
from pathlib import Path
import subprocess
import sys


ROOT = Path(__file__).resolve().parent.parent


def batch(commands, rows):
    raw = "".join(line + "\n" for line in rows)
    outputs = [
        subprocess.run(command, input=raw, text=True, capture_output=True, check=True).stdout
        for command in commands
    ]
    assert outputs[0] == outputs[1], "OCaml and Python outputs differ"
    return outputs[0]


def inspect(lines, output):
    counts = Counter()
    reports = output.splitlines()
    assert len(lines) == len(reports)
    for line, report in zip(lines, reports):
        name, *parameters = line.split("\t")
        seed, steps, left, right, target = map(int, parameters)
        label, low, high, alarm, refined_alarm, violation, values = report.split("\t")
        assert label == name
        reached = {seed + count * right + (steps - count) * left for count in range(steps + 1)}
        assert [int(value) for value in values.split(",")] == sorted(reached), name
        assert (int(low), int(high)) == (min(reached), max(reached)), name
        alarm = alarm == "true"
        refined_alarm = refined_alarm == "true"
        violation = violation == "true"
        assert alarm == (min(reached) <= target <= max(reached)), name
        assert refined_alarm == (alarm and (left % 2 != 0 or right % 2 != 0 or
                                           (seed - target) % 2 == 0)), name
        assert violation == (target in reached), name
        assert not refined_alarm or alarm, name
        assert not violation or refined_alarm, name
        counts["cases"] += 1
        counts["violations"] += violation
        counts["interval_alarms"] += alarm
        counts["interval_false_alarms"] += alarm and not violation
        counts["parity_alarms"] += refined_alarm
        counts["parity_false_alarms"] += refined_alarm and not violation
    return dict(counts)


def main():
    commands = [[sys.argv[1]], [sys.executable, str(ROOT / "code/python/interval.py")]]
    fixtures = (ROOT / "data/cases.tsv").read_text().splitlines()
    result = batch(commands, fixtures)
    assert result == (ROOT / "data/expected.tsv").read_text()
    print("Fixtures:", inspect(fixtures, result))
    print(result, end="")

    grid = [
        "\t".join(map(str, (f"grid-{i}", seed, steps, left, right, target)))
        for i, (seed, steps, (left, right), target) in enumerate(product(
            range(-2, 3), range(7), combinations_with_replacement(range(-3, 4), 2),
            range(-12, 13)
        ))
    ]
    print("Exhaustive parameter grid:", inspect(grid, batch(commands, grid)))

    negative_cases = [
        "few\t0\t1\t2",
        "bad name\t0\t1\t0\t2\t1",
        "many\t0\t13\t0\t2\t1",
        "negative\t0\t-1\t0\t2\t1",
        "unordered\t0\t1\t5\t2\t1",
        "range\t1000001\t1\t0\t2\t1",
        "hex\t0\t1\t0x10\t16\t1",
        "underscore\t0\t1\t0\t2\t1_0",
        "minus\t0\t1\t-\t2\t1",
        "huge\t0\t1\t0\t2\t99999999999999999999",
        "",
    ]
    for line in negative_cases:
        for command in commands:
            rejected = subprocess.run(command, input=line + "\n", text=True, capture_output=True)
            assert rejected.returncode == 2 and not rejected.stdout, (line, rejected)
            assert "invalid input" in rejected.stderr, (line, rejected)
    print(f"Both implementations rejected all {len(negative_cases)} malformed rows.")


if __name__ == "__main__":
    main()
