#!/usr/bin/env python3
"""Check an MPI solver against a small serial oracle or audit saved trial CSVs.

    python scripts/verify.py --exe ./solver --launcher "mpiexec"
    python scripts/verify.py --csv results/native.csv

The CSV audit checks the accounting and reported convergence. Only the launch
mode recomputes the residual from all solution entries and checks every entry.
Uses Python 3.10+ and the standard library. No shell is invoked.
"""
import argparse
import csv
import io
import math
import os
from pathlib import Path
import shlex
import subprocess
import tempfile

WIDTHS = (1, 2, 4, 8)
TOL = 1e-8
ROUNDING = 2e-14
COUNTS = "ranks hosts rows cols trial order s iterations checks halo_msgs halo_bytes " \
         "check_msgs check_bytes reduce_msgs reduce_bytes messages bytes updates"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def serial(h, w):
    """Use global coordinates, zero outside the domain and two distinct iterates."""
    b = {(i, j): 1 + (17*i + 13*j) % 31 / 32 for i in range(h) for j in range(w)}
    scale = max(b.values())

    def neighbors(x, i, j):
        return ((x.get((i-1, j), 0.) + x.get((i+1, j), 0.)) +
                (x.get((i, j-1), 0.) + x.get((i, j+1), 0.)))

    def residual(x):
        return max(abs(b[i, j] - (5*x[i, j] - neighbors(x, i, j)))
                   for i, j in b) / scale

    x = dict.fromkeys(b, 0.)
    for k in range(1, 1001):
        x = {(i, j): (b[i, j] + neighbors(x, i, j)) / 5 for i, j in b}
        if k % 8 == 0 and residual(x) <= TOL:
            return k, x, residual
    raise ValueError("serial reference failed to converge")


def audit(text):
    """Validate complete four-width trials, including diagnostic traffic."""
    records = csv.DictReader(io.StringIO(text.strip().lstrip("\ufeff")))
    required = set(COUNTS.split()) | {"residual", "seconds"}
    fields = records.fieldnames or []
    require(required <= set(fields) and len(set(fields)) == len(fields),
            f"missing or duplicate CSV fields: {sorted(required - set(fields))}")
    groups, convergence, rows = {}, {}, []
    for line, row in enumerate(records, 2):
        label = f"CSV line {line}"
        require(None not in row and None not in row.values(), f"{label}: ragged record")
        try:
            d = {name: int(row[name]) for name in COUNTS.split()}
            r, t = float(row["residual"]), float(row["seconds"])
        except (TypeError, ValueError) as exc:
            raise ValueError(f"{label}: invalid numeric field: {exc}") from exc
        p, n, h, w = d["ranks"], d["hosts"], d["rows"], d["cols"]
        s, k, trial, order = d["s"], d["iterations"], d["trial"], d["order"]
        require(1 <= n <= p and h >= 8*p and w > 0, f"{label}: invalid problem or placement")
        require(trial >= 1 and 1 <= order <= 4 and s in WIDTHS, f"{label}: invalid schedule")
        require(k > 0 and k % 8 == 0, f"{label}: invalid iteration count {k}")
        require(math.isfinite(t) and t > 0, f"{label}: invalid seconds {t}")
        require(0 <= r <= TOL, f"{label}: invalid relative residual {r}")

        # Each of p-1 cuts has two directions. Per block, each side
        # independently computes (s-1) + (s-2) + ... + 1 extra rows.
        sides, blocks, checks = 2*(p-1), k//s, k//8
        row_bytes = 8*(w+2)
        expected = dict(checks=checks, halo_msgs=sides*blocks,
                        halo_bytes=sides*blocks*s*row_bytes,
                        check_msgs=sides*checks, check_bytes=sides*checks*row_bytes,
                        reduce_msgs=sides*checks, reduce_bytes=sides*checks*8,
                        updates=k*h*w + blocks*sides*sum(range(s))*w)
        for suffix in ("msgs", "bytes"):
            name = "messages" if suffix == "msgs" else suffix
            expected[name] = sum(expected[f"{part}_{suffix}"]
                                 for part in ("halo", "check", "reduce"))
        for name, value in expected.items():
            require(d[name] == value, f"{label}: {name}={d[name]}, expected {value}")

        key = (p, n, h, w)
        k0, r0 = convergence.setdefault(key, (k, r))
        require(k == k0 and abs(r - r0) <= ROUNDING, f"{label}: inconsistent convergence")
        groups.setdefault((*key, trial), []).append((s, order))
        rows.append(dict(d, residual=r, seconds=t))

    require(rows, "no measured trials")
    for key, entries in groups.items():
        require(sorted(s for s, _ in entries) == list(WIDTHS) and
                sorted(o for _, o in entries) == [1, 2, 3, 4],
                f"trial {key}: missing or duplicate width/order")
    return rows


def launch(exe, launcher, timeout):
    require(exe.is_file(), f"solver executable not found: {exe}")
    # ragged slabs at p=2 and p=3, exact minimum slab height at p=1 and p=4.
    # The one-column RHS exercises normalization when its maximum is below 1.9375.
    cases = [(1, 8, 1), (2, 17, 37), (3, 26, 31), (4, 32, 33)]
    parts = shlex.split(launcher, posix=os.name != "nt")
    if os.name == "nt":
        parts = [arg[1:-1] if arg.startswith('"') and arg.endswith('"') else arg
                 for arg in parts]
    require(parts, "empty launcher")
    if not any("{n}" in arg for arg in parts):
        parts += ["-n", "{n}"]
    with tempfile.TemporaryDirectory(prefix="jacobi-check-", dir=Path.cwd()) as folder:
        for p, h, w in cases:
            prefix = Path(folder) / f"p{p}"
            cmd = [arg.replace("{n}", str(p)) for arg in parts]
            cmd += [str(exe.resolve()), str(h), str(w), "1", str(prefix)]
            run = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
            require(run.returncode == 0, f"launch failed ({run.returncode}): "
                    f"{run.stderr.strip()} {run.stdout.strip()}")
            rows = audit(run.stdout)
            require(len(rows) == 4, f"p={p}: expected one trial")
            k, x, residual = serial(h, w)
            for d in rows:
                s = d["s"]
                label = f"p={p}, s={s}"
                require((d["ranks"], d["rows"], d["cols"], d["trial"]) == (p, h, w, 1),
                        f"{label}: wrong problem, trial or rank count")
                require(d["iterations"] == k, f"{label}: expected first passing check at {k}")
                values = list(map(float, Path(f"{prefix}.{s}.txt").read_text().split()))
                require(len(values) == h*w, f"{label}: expected {h*w} entries")
                y = dict(zip(x, values))
                for ij, value in y.items():
                    require(abs(value - x[ij]) <= ROUNDING,
                            f"{label}: x{ij}={value}, expected {x[ij]}")
                r = residual(y)
                require(r <= TOL and abs(r - d["residual"]) <= ROUNDING,
                        f"{label}: recomputed residual {r}, reported {d['residual']}")
            print(f"PASS {p} ranks, {h} x {w}, all four widths, {k} iterations, "
                  f"{4*h*w} entries checked")


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--exe", type=Path, help="local or shared-path solver executable")
    mode.add_argument("--csv", type=Path, nargs="+", help="audit complete trial CSVs")
    parser.add_argument("--launcher", default="mpiexec",
                        help='launcher prefix, e.g. "mpiexec -localonly" or "srun -n {n}"')
    parser.add_argument("--timeout", type=float, default=120, help="seconds per launch")
    args = parser.parse_args()
    try:
        if args.csv:
            for path in args.csv:
                rows = audit(path.read_text(encoding="utf-8-sig"))
                print(f"PASS {path}: {len(rows)} runs, {len(rows)//4} complete trials")
        else:
            launch(args.exe, args.launcher, args.timeout)
    except (ValueError, OSError, subprocess.TimeoutExpired) as exc:
        parser.exit(1, f"FAIL: {exc}\n")


if __name__ == "__main__":
    main()
