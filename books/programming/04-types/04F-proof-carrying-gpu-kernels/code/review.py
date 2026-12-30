"""Reconcile Lean, host simulation and offline compiler evidence for this lab."""
from pathlib import Path
import csv
from statistics import median
import subprocess
import sys
import time
from generate import generate, load

def require(test, msg):
    if not test:
        raise ValueError(msg)

def check():
    require(Path("lean/Certificates.lean").read_text() == generate(), "stale proof file")
    shapes = load()
    rows = list(csv.DictReader(Path("evidence/trace.csv").read_text().splitlines()))
    require(len(shapes) == len(rows), "shape count")
    for (split,h,w), row in zip(shapes, rows):
        require((split,h,w) == (row["split"],int(row["rows"]),int(row["cols"])), "row identity")
        require(int(row["writes"]) == h*w, "wrong cell count")
        require(int(row["invalid_plain_lanes"]) == ((h+7)//8)*((w+15)//16)*128-h*w, "tail count")
    held = [r for r in rows if r["split"] == "holdout"]
    full = sum(int(r["invalid_plain_lanes"]) == 0 for r in held)
    lines = Path("evidence/measure.log").read_text().splitlines()
    require(lines[0] == f"plain={full}/{len(held)} masked={len(held)}/{len(held)}", "coverage")
    times = []
    for i, row in enumerate(csv.DictReader(lines[1:]), 1):
        require(int(row["batch"]) == i and int(row["rounds"]) == 1000, "batch identity")
        require(int(row["accepted"]) == 1000*(full+len(held)), "acceptance count")
        n = int(row["checks"])
        require(n == 2000*len(held) and int(row["elapsed_ns"]) > 0, "timer or denominator")
        times.append(int(row["elapsed_ns"]) / n)
    require(len(times) == 7, "missing batch")
    print(f"{len(held)} held out, {full} plain, {len(held)} masked, {sum(int(r['writes']) for r in held)} held-out writes")
    print(f"ns/decision including loop, min {min(times):.2f}, median {median(times):.2f}, max {max(times):.2f}")
    mlir = Path("evidence/canonical.mlir").read_text()
    require(mlir.index("scf.if") < mlir.index("memref.load") < mlir.index("memref.store"), "MLIR order")
    ptx = Path("evidence/copy.ptx").read_text().split(".visible .entry")
    require(len(ptx) == 3, "two PTX entry points required")
    masked, plain = [next(part for part in ptx[1:] if flag in part.splitlines()[0])
                     for flag in ["ILb1E", "ILb0E"]]
    require(masked.index("bra") < masked.index("ld.global") < masked.index("st.global"), "PTX order")
    require("bra" not in plain and "st.global" in plain and "ld.global" in plain, "plain variant")
    print("Inspected expected syntax in MLIR and PTX. No device launch or binary proof.")

if __name__ == "__main__":
    check()
    if sys.argv[1:] == ["--time-proofs"]:
        for i in range(4):
            start = time.perf_counter_ns()
            subprocess.run(["lean","-j1","Certificates.lean"],check=True,cwd="lean")
            elapsed = time.perf_counter_ns() - start
            if i:
                print(f"Lean file check {i}, wall ns {elapsed}")
