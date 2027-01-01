"""Summarize one backend's device CSV and separately measured schedule-build costs."""
import argparse
import csv
import math
from pathlib import Path
import statistics


def summarize(rows, build_us, uses, resolution):
    if not rows or uses < 1 or resolution < 0:
        raise ValueError("empty case or invalid experiment settings")
    pairs = []
    seen = set()
    for row in rows:
        i, a, b = int(row["pair"]), float(row["staged_us"]), float(row["persistent_us"])
        if i in seen or not (math.isfinite(a) and math.isfinite(b)) or min(a, b) <= 0:
            raise ValueError("duplicate pair or invalid latency")
        seen.add(i)
        pairs.append(a - b)
    lo, hi = min(pairs), max(pairs)
    if lo > resolution:
        ordering = "persistent faster in all recorded pairs"
    elif hi < -resolution:
        ordering = "staged faster in all recorded pairs"
    else:
        ordering = "ordering unresolved at this resolution"
    return statistics.median(pairs), lo, hi, build_us / uses, ordering


def self_test():
    rows = [
        {"pair": 0, "staged_us": 10, "persistent_us": 7},
        {"pair": 1, "staged_us": 12, "persistent_us": 8},
    ]
    assert summarize(rows, 18, 3, 0.2) == (
        3.5, 3, 4, 6, "persistent faster in all recorded pairs")
    assert summarize(rows, 18, 3, 3.5)[-1] == "ordering unresolved at this resolution"
    assert (7 - 1) * 20 == 120
    print("paired analysis checked on synthetic fixtures; these values are not measurements")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--device", type=Path)
    parser.add_argument("--scheduling", type=Path)
    parser.add_argument("--graph", help="graph name for a CUDA file without a graph column")
    parser.add_argument("--uses", type=int, default=1)
    parser.add_argument("--resolution-us", type=float, default=0.5)
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return
    if not args.device or not args.scheduling:
        parser.error("supply the device CSV and the CPU scheduling CSV")
    by_graph = {}
    with args.device.open() as fp:
        for row in csv.DictReader(fp):
            graph = row.get("graph", args.graph)
            if not graph:
                parser.error("--graph is required for a CUDA CSV")
            by_graph.setdefault(graph, []).append(row)
    build = {}
    with args.scheduling.open() as fp:
        for row in csv.DictReader(fp):
            build.setdefault(row["graph"], []).append(int(row["build_ns"]) / 1000)
    for graph, rows in by_graph.items():
        center, lo, hi, amortized, label = summarize(
            rows, statistics.median(build[graph]), args.uses, args.resolution_us)
        print(f"{graph}: staged minus persistent {center:.3f} us, range {lo:.3f} to {hi:.3f}; {label}")
        print(f"{graph}: shared amortized CPU schedule construction {amortized:.3f} us per use")


if __name__ == "__main__":
    main()
