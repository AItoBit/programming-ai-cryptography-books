"""Compare paired event gaps, explicitly labelling synthetic and measured input."""
import argparse
import csv
import json
import math
from pathlib import Path
from statistics import median

FIELDS = ("origin_lo", "origin_hi", "host_a", "host_b", "host_done",
          "a_start", "a_end", "b_start", "b_end")


def analyze(path):
    grouped = {}
    with path.open(newline="") as file:
        for row in csv.DictReader(file):
            i, mode = int(row["trial"]), row["mode"]
            lo, hi, ha, hb, done, a, b, c, d = (float(row[k]) for k in FIELDS)
            if not all(map(math.isfinite, (lo, hi, ha, hb, done, a, b, c, d))):
                raise ValueError("non-finite timestamp")
            if not (0 <= lo <= hi <= ha <= hb <= done and 0 <= a <= b <= c <= d):
                raise ValueError("reversed host or same-stream order")
            pair = grouped.setdefault(i, {})
            if mode not in ("fence", "stream") or mode in pair:
                raise ValueError("invalid or duplicate mode")
            pair[mode] = {"a_end_window_us": [lo+b, hi+b], "gap_us": c-b,
                          "work_a_us": b-a, "host_elapsed_us": done-ha,
                          "anchor_width_us": hi-lo}
    rows = []
    for i, pair in sorted(grouped.items()):
        if pair.keys() != {"fence", "stream"}:
            raise ValueError("incomplete pair")
        f, s = pair["fence"], pair["stream"]
        rows.append({"trial": i, **pair, "gap_reduction_us": f["gap_us"]-s["gap_us"],
                     "work_change_us": f["work_a_us"]-s["work_a_us"]})
    if not rows:
        raise ValueError("empty trace")
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    rows = analyze(args.input)
    differences = [r["gap_reduction_us"] for r in rows]
    if args.self_test:
        assert differences == [19.0, 7.0]
        assert rows[0]["fence"]["a_end_window_us"] == [131.0, 139.0]
        assert all(r["work_change_us"] == 0 for r in rows)
    result = {"source": "synthetic fixture" if args.self_test else "user-labelled device trace",
              "paired": rows, "median_gap_reduction_us": median(differences)}
    args.output.write_text(json.dumps(result, indent=2) + "\n")
    if args.self_test:
        bad = args.input.read_text().replace(",31,55,73", ",56,55,73")
        file = args.output.with_name("negative.csv")
        try:
            file.write_text(bad)
            try:
                analyze(file)
            except ValueError as error:
                assert "reversed" in str(error)
            else:
                raise AssertionError("bad ordering accepted")
        finally:
            file.unlink()
    print(f"{result['source']}: {len(rows)} pairs; median gap difference {median(differences)} us")


if __name__ == "__main__":
    main()
