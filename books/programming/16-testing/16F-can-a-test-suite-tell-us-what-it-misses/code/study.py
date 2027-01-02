"""Estimate missing label mass before evaluating held-out changes."""
import csv
from fractions import Fraction
import json
from math import sqrt
from pathlib import Path
import random
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
D = json.loads((ROOT / "data/study.json").read_text())
DOMAIN = list(range(-120, 121))
CHANGES = ("low", "high", "pinhole", "known")
SUITE = D["suite"]


def region(x):
    bounds = ((-100, "low"), (-1, "negative"), (0, "zero"),
              (9, "small"), (99, "middle"), (120, "high"))
    return next(name for maximum, name in bounds if x <= maximum)


def python_reference(x):
    tag = region(x)
    if tag == "low":
        return tag, -100
    if tag in {"negative", "zero"}:
        return tag, x
    if tag == "small":
        return tag, x + x
    if tag == "middle":
        return tag, x + 10
    return tag, 120


def native(executable, mode, inputs):
    data = "\n".join(map(str, inputs)) + "\n"
    command = subprocess.run([executable, mode], input=data, text=True,
                             capture_output=True, check=True)
    rows = {}
    for x, line in zip(inputs, command.stdout.splitlines(), strict=True):
        index, tag, value, *others = line.split(",")
        baseline = tag, int(value)
        assert int(index) == x and baseline == python_reference(x), (x, baseline)
        rows[x] = baseline, tuple(map(int, others))
    return rows


def draw(design, phase):
    generator = random.Random(D[f"{design}_{phase}_seed"])
    for _ in range(D["count"]):
        if design == "boundary" and generator.getrandbits(1):
            yield generator.choice(D["boundaries"])
        else:
            yield generator.choice(DOMAIN)


def exact_mass(design, event):
    uniform = Fraction(sum(map(event, DOMAIN)), len(DOMAIN))
    if design == "uniform":
        return uniform
    oversample = Fraction(sum(map(event, D["boundaries"])), len(D["boundaries"]))
    return (uniform + oversample) / 2


def summary(indicators):
    n = len(indicators)
    total = sum(indicators)
    estimate = total / n
    z = 1.959963984540054
    factor = 1 + z*z/n
    center = (estimate + z*z/(2*n))/factor
    radius = z*sqrt((estimate*(1-estimate) + z*z/(4*n))/n)/factor
    return total, estimate, max(0.0, center-radius), min(1.0, center+radius)


def run(executable, evidence):
    suite = native(executable, "baseline", SUITE)
    covered = {row[0][0] for row in suite.values()}
    assert covered == {"negative", "zero", "small", "middle"}

    def gap(x):
        return region(x) not in covered

    assert exact_mass("uniform", gap) == Fraction(42, 241)
    assert exact_mass("boundary", gap) == Fraction(2317, 7230)
    designs = ("uniform", "boundary")
    with (evidence / "forecasts.csv").open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["design", "n", "uncovered_hits", "estimate", "wilson_lo", "wilson_hi", "exact_mass"])
        for design in designs:
            report = summary([gap(x) for x in draw(design, "forecast")])
            writer.writerow([design, D["count"], *report, str(exact_mass(design, gap))])
            print(f"{design}: forecast {report[0]}/{D['count']}; exact mass {exact_mass(design, gap)}")
    # No candidate change outcomes are obtained until the forecast file is closed.
    raw = native(executable, "holdout", DOMAIN)
    changed = {}
    with (evidence / "complete-domain.csv").open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["input", "region", "baseline", *CHANGES])
        for x, ((tag, value), variants) in raw.items():
            assert len(variants) == len(CHANGES)
            changed[x] = tuple(other != value for other in variants)
            writer.writerow([x, tag, value, *variants])
    detected = [any(changed[x][i] for x in SUITE) for i in range(len(CHANGES))]
    assert detected == [False, False, False, True]
    assert sum(gap(x) for x in DOMAIN) == 42
    assert changed[5][2] and not gap(5)
    assert not changed[4][2] and not changed[6][2]
    assert all(not changed[x][i] or gap(x) for x in DOMAIN for i in (0, 1))
    with (evidence / "held-out.csv").open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["design", "variant", "suite_detected", "changes_inside_covered",
                         "n", "escaped_hits", "estimate", "wilson_lo", "wilson_hi", "exact_escaped_mass"])
        for design in designs:
            validation = list(draw(design, "validation"))
            for i, name in enumerate(CHANGES):
                within = sum(changed[x][i] and not gap(x) for x in DOMAIN)
                escaped = [changed[x][i] and not detected[i] for x in validation]
                bound = exact_mass(design, lambda x: changed[x][i] and not detected[i])
                writer.writerow([design, name, int(detected[i]), within, D["count"],
                                 *summary(escaped), str(bound)])
                print(f"{design} {name}: escaped {sum(escaped)}/{D['count']}; exact {bound}")
    invalid = subprocess.run([executable, "baseline"], input="121\n",
                             capture_output=True, text=True)
    assert invalid.returncode != 0 and "outside" in invalid.stderr
    print("241 independent baseline comparisons; four held-out changes, one detected by the initial suite")


if __name__ == "__main__":
    run(sys.argv[1], Path(sys.argv[2]))
