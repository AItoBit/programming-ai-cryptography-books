import csv
from fractions import Fraction
import os
from pathlib import Path

import pytest

from converter import convert
from solutions import PROBES, first_failure, injected

ROOT = Path(__file__).resolve().parents[1]
with (ROOT / "data/conversions.csv").open(newline="") as table:
    CASES = tuple(csv.DictReader(table))


@pytest.mark.parametrize("case", CASES, ids=[row["case"] for row in CASES])
def test_table(case):
    mutation = os.getenv("CONVERTER_MUTANT")
    args = case["value"], case["source"], case["target"]
    actual = injected(mutation, *args) if mutation else convert(*args)
    expected = Fraction(case["exact"])
    assert actual == expected, (
        f"{case['value']} {case['source']} to {case['target']}: "
        f"expected {expected}, observed {actual}"
    )


@pytest.mark.parametrize("value,source,target,error", [
    ("-1", "K", "C", ValueError),
    ("-273.16", "C", "F", ValueError),
    ("32", "F", "X", ValueError),
    ("not-a-number", "K", "F", ValueError),
    ("1/0", "C", "F", ZeroDivisionError),
    (False, "C", "F", TypeError),
    (0.5, "C", "F", TypeError),
])
def test_rejects_invalid_input(value, source, target, error):
    with pytest.raises(error):
        convert(value, source, target)


@pytest.mark.parametrize("value", PROBES)
def test_round_trip_and_path(value):
    f = convert(value, "C", "F")
    k = convert(value, "C", "K")
    assert convert(f, "F", "C") == value
    assert convert(k, "K", "F") == f


def test_scale_witness_and_neutral_probe():
    assert injected("scale", 0, "C", "F") == convert(0, "C", "F")
    assert first_failure("scale") == (1, Fraction(169, 5), Fraction(34))


def test_offset_witness():
    assert first_failure("offset") == (0, Fraction(32), Fraction(33))
