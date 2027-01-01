"""Compare proposed and human layouts within the same observed block."""
import csv
from collections import defaultdict
from pathlib import Path
from statistics import median, quantiles
import sys


def paired_ratio(path):
    pairs = defaultdict(dict)
    with path.open() as stream:
        for row in csv.DictReader(stream):
            key = (row["trial"], row.get("edit"))
            assert row["layout"] not in pairs[key]
            pairs[key][row["layout"]] = int(row["ns"])
    assert all(set(panel) == {"human", "history-only", "combined"} for panel in pairs.values())
    ratios = [panel["combined"] / panel["human"] for panel in pairs.values()]
    q1, _, q3 = quantiles(ratios, n=4, method="inclusive")
    return len(ratios), median(ratios), q1, q3, sum(ratio > 1.0 for ratio in ratios)


if __name__ == "__main__":
    root = Path(sys.argv[1])
    print("experiment,pairs,median,quartile1,quartile3,combined_slower")
    for name in ("runtime", "incremental"):
        count, center, q1, q3, slower = paired_ratio(root / (name + ".csv"))
        print(f"{name},{count},{center:.3f},{q1:.3f},{q3:.3f},{slower}")
