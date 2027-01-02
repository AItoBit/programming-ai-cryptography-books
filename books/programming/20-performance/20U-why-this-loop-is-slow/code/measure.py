import csv
import io
from collections import defaultdict
from pathlib import Path
from statistics import median
import subprocess
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

root = Path(__file__).resolve().parent.parent
out = root / "evidence"
exe = sys.argv[1]
methods = ["row", "column", "blocked"]
columns = ["rows", "cols", "bytes", "trial", "method", "elapsed_ns", "checksum"]


def sample(rows, cols):
    run = subprocess.run([exe, str(rows), str(cols)], text=True, capture_output=True, check=True)
    records = list(csv.DictReader(io.StringIO(run.stdout)))
    assert len(records) == 27
    whole, remainder = divmod(rows * cols, 97)
    exact = whole * sum(range(97)) + sum(range(remainder))
    for idx, row in enumerate(records):
        assert int(row["rows"]) == rows and int(row["cols"]) == cols
        assert int(row["bytes"]) == 4 * rows * cols
        assert int(row["trial"]) == idx // 3 + 1
        assert row["method"] == methods[(idx // 3 + idx % 3) % 3]
        assert int(row["checksum"]) == exact and int(row["elapsed_ns"]) > 0
    return records


def main():
    for shape in [(1, 1), (1, 7), (2, 3), (31, 33), (33, 35), (97, 1)]:
        views = sample(*shape)
        exact = sum(index % 97 for index in range(shape[0] * shape[1]))
        assert all(int(row["checksum"]) == exact for row in views)
    for args in [[], ["0", "1"], ["1", "-1"], ["3x", "7"], ["1", "4097"],
                 ["99999999999999999999999999999999", "1"], ["4", "5", "6"]]:
        r = subprocess.run([exe, *args], text=True, capture_output=True, check=False)
        assert r.returncode == 2 and not r.stdout and "expected rows" in r.stderr
    tiny = subprocess.run([sys.argv[2], "2", "3"], text=True, capture_output=True, check=True)
    assert {int(r["checksum"]) for r in csv.DictReader(io.StringIO(tiny.stdout))} == {15}
    expected = list(csv.DictReader((root / "data/shapes.csv").open()))
    raw = []
    for row in expected:
        raw.extend(sample(int(row["rows"]), int(row["cols"])))
    with (out / "samples.csv").open("w") as stream:
        writer = csv.DictWriter(stream, fieldnames=columns, lineterminator="\n")
        writer.writeheader()
        writer.writerows(raw)

    groups = defaultdict(list)
    for row in raw:
        groups[(row["rows"], row["cols"], row["method"])].append(int(row["elapsed_ns"]))
    results = []
    for row in expected:
        rows, cols = row["rows"], row["cols"]
        for method in methods:
            values = groups[(rows, cols, method)]
            assert len(values) == 9
            results.append((int(rows), int(cols), 4 * int(rows) * int(cols), method,
                            min(values), median(values), max(values)))
    with (out / "summary.csv").open("w") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["rows", "cols", "bytes", "method", "min_ns", "median_ns", "max_ns"])
        writer.writerows(results)

    fig, ax = plt.subplots(figsize=(8.4, 4.8), layout="constrained")
    for method, color in zip(methods, ["#124f8c", "#9b3527", "#246b4f"]):
        series = [item for item in results if item[3] == method]
        scale = [item[2] / 1024 for item in series]
        center = [item[5] / 1e3 for item in series]
        minimum = [item[4] / 1e3 for item in series]
        maximum = [item[6] / 1e3 for item in series]
        ax.loglog(scale, center, marker="o", label=method, color=color)
        ax.fill_between(scale, minimum, maximum, color=color, alpha=0.16)
    ax.set_xlabel("Matrix working set (KiB)")
    ax.set_ylabel("Traversal elapsed time (µs)")
    ax.set_title("One matrix, three traversal orders")
    ax.grid(True, which="major", alpha=0.25)
    ax.legend(title="Median, range shaded")
    fig.savefig(out / "traversal.png", dpi=180)
    print(f"Verified {len(raw)} timed observations, 6 edge shapes and 7 invalid invocations.")
    print(f"Matplotlib {matplotlib.__version__}")
    print((out / "summary.csv").read_text(), end="")


if __name__ == "__main__":
    main()
