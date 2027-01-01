"""Summarize alternating paired trials without conflating elapsed time and energy."""
import argparse
import csv
from pathlib import Path
from statistics import median


def summarize(path, use_energy=False):
    pairs = {}
    with path.open() as stream:
        for row in csv.DictReader(stream):
            index, tag = int(row["pair"]), row["variant"]
            pair = pairs.setdefault(index, {})
            if tag not in {"A","B"} or tag in pair:
                raise ValueError(f"duplicate or unknown trial at {index}")
            pair[tag] = row
    if not pairs or sorted(pairs) != list(range(1, len(pairs)+1)):
        raise ValueError("missing pair")
    left, right = [], []
    field = "energy_uj" if use_energy else "host_elapsed_ns"
    unit = "microjoules in sensor domain" if use_energy else "nanoseconds"
    for k, pair in pairs.items():
        if set(pair) != {"A","B"}:
            raise ValueError(f"incomplete pair {k}")
        a, b = pair["A"], pair["B"]
        expect = ("1","2") if k%2 else ("2","1")
        if (a["position"],b["position"]) != expect:
            raise ValueError(f"invalid observation order at pair {k}")
        for r in (a,b):
            if tuple(int(r[key]) for key in ("ticks","acc","cursor","checksum")) != (2097152,0,0,2097152):
                raise ValueError(f"state or ticks differ at pair {k}")
            if use_energy and int(r["energy_window_ns"]) < int(r["host_elapsed_ns"]):
                raise ValueError(f"sensor window does not enclose workload at pair {k}")
        left.append(int(a[field]))
        right.append(int(b[field]))
    if min(*left,*right) <= 0:
        raise ValueError("nonpositive or below-resolution observation")
    ratios = [b/a for a,b in zip(left,right)]
    print(f"{len(left)} pairs; {unit}; common exact abstract count=2097152")
    print(f"A median={median(left):g}; range={min(left)}..{max(left)}")
    print(f"B median={median(right):g}; range={min(right)}..{max(right)}")
    print(f"paired B/A median={median(ratios):.6f}; range={min(ratios):.6f}..{max(ratios):.6f}")
    print(f"pairs where B exceeds A={sum(x>1 for x in ratios)}")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("samples", type=Path)
    p.add_argument("--energy", action="store_true")
    a = p.parse_args()
    summarize(a.samples,a.energy)
