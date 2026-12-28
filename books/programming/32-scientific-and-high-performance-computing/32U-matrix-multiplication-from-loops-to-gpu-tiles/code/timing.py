"""Analyze the reproducible experiment in Chapter 4."""

import argparse
import csv
import math
from statistics import median


def logical_reads(m, k, n, width):
    """Return the naive and tiled counts of valid input-element loads."""
    if min(m, k, n, width) <= 0:
        raise ValueError("matrix dimensions and tile width must be positive")
    row_blocks = (m + width - 1) // width
    column_blocks = (n + width - 1) // width
    return 2 * m * k * n, m * k * column_blocks + k * n * row_blocks


def summarize(lines):
    """Read exactly seven paired, positive CUDA timings and summarize them."""
    header = "kernel,sample,ms_per_launch"
    lines = iter(lines)
    if not any(line.strip() == header for line in lines):
        raise ValueError("timing table missing")
    samples = {"naive": {}, "tiled": {}}
    for row in csv.reader(lines):
        if not row:
            continue
        name, number, duration = row
        index = int(number)
        ms = float(duration)
        if name not in samples or index not in range(7) or index in samples[name]:
            raise ValueError("unexpected or duplicate sample")
        if not math.isfinite(ms) or ms <= 0:
            raise ValueError("duration must be positive and finite")
        samples[name][index] = ms
    if any(len(group) != 7 for group in samples.values()):
        raise ValueError("timing table incomplete")
    naive, tiled = (list(samples[name].values()) for name in ("naive", "tiled"))
    return median(naive), median(tiled), (min(naive), max(naive)), (min(tiled), max(tiled))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", nargs="?", type=argparse.FileType("r"))
    args = parser.parse_args()
    if args.log is None:
        print("Logical reads (naive, tiled):", logical_reads(513, 257, 385, 16))
        return
    try:
        with args.log:
            naive, tiled, naive_range, tiled_range = summarize(args.log)
    except ValueError as error:
        parser.error(str(error))
    print(f"Naive median {naive:.6f} ms, range {naive_range}")
    print(f"Tiled median {tiled:.6f} ms, range {tiled_range}")
    print(f"Ratio of medians (naive/tiled): {naive / tiled:.3f}x")


if __name__ == "__main__":
    main()
