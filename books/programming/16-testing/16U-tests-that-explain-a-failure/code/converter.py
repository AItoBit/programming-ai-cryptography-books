"""Convert exact temperature values on the C, F and K scales."""
import argparse
from fractions import Fraction

ENCODING = {
    "C": (900, 245835),
    "F": (500, 229835),
    "K": (900, 0),
}


def convert(value: Fraction | int | str, source: str, target: str) -> Fraction:
    if isinstance(value, bool) or not isinstance(value, (Fraction, int, str)):
        raise TypeError("temperature must be a Fraction, integer or exact numeral")
    try:
        source_slope, source_offset = ENCODING[source]
        target_slope, target_offset = ENCODING[target]
    except KeyError as exc:
        raise ValueError(f"unknown temperature scale: {exc.args[0]}") from exc
    pivot = source_slope * Fraction(value) + source_offset
    if pivot < 0:
        raise ValueError("temperature is below absolute zero")
    return (pivot - target_offset) / target_slope


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("value")
    parser.add_argument("source", choices=ENCODING)
    parser.add_argument("target", choices=ENCODING)
    args = parser.parse_args()
    try:
        print(convert(args.value, args.source, args.target))
    except (ValueError, ZeroDivisionError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
