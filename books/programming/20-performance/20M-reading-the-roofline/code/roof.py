import csv
from pathlib import Path
from statistics import median
import math
import sys

root = Path(__file__).resolve().parent.parent


def calculate(path, backend):
    with (root / "data/workloads.csv").open() as stream:
        expected = {row["workload"]: (int(row["cells"]), int(row["rounds"]))
                    for row in csv.DictReader(stream)}
    groups = {name: {} for name in expected}
    for row in csv.DictReader(path.open()):
        if row["backend"] != backend:
            raise ValueError("mixed backends")
        name = row["workload"]
        cells, rounds = int(row["cells"]), int(row["rounds"])
        ns, trial = float(row["elapsed_ns"]), int(row["trial"])
        if not math.isfinite(ns) or ns <= 0 or (cells, rounds) != expected.get(name):
            raise ValueError("invalid sample")
        if trial not in range(1, 6) or trial in groups[name]:
            raise ValueError("invalid repetition")
        groups[name][trial] = ns
    if any(set(bucket) != set(range(1, 6)) for bucket in groups.values()):
        raise ValueError("incomplete evidence")

    n, _ = expected["copy"]
    bandwidth = 8 * n / median(groups["copy"].values())
    n, depth = expected["compute"]
    compute = 2 * n * depth / median(groups["compute"].values())
    results = []
    for name, (n, steps) in expected.items():
        values = groups[name].values()
        op_count, byte_count = 2 * n * steps, 8 * n
        intensity = op_count / byte_count
        measured = op_count / median(values)
        roof = min(compute, bandwidth * intensity)
        efficiency = measured / roof if roof else None
        results.append((backend, name, min(values), median(values), max(values),
                        byte_count, op_count, intensity, measured, roof, efficiency))
    return bandwidth, compute, results


def main():
    path, backend = Path(sys.argv[1]), sys.argv[2]
    if backend not in {"cpu", "cuda"}:
        raise ValueError("expected cpu or cuda")
    bandwidth, compute, rows = calculate(path, backend)
    out = Path(sys.argv[3])
    with out.open("w") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["backend", "workload", "min_ns", "median_ns", "max_ns",
                         "logical_bytes", "flops", "intensity", "measured_gflops",
                         "empirical_roof_gflops", "efficiency"])
        writer.writerows(rows)
    print(f"{backend} anchors: copy {bandwidth:.3f} logical GB/s, compute {compute:.3f} GFLOP/s")
    print(out.read_text(), end="")


if __name__ == "__main__":
    main()
