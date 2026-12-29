"""Recompute 32P and 32F reports from pinned observations, without a cluster."""
from pathlib import Path
import argparse
import csv
import hashlib
import os
import platform
import subprocess
import sys
import tempfile

import numpy as np

HERE = Path(__file__).resolve().parent
P = "32P-reproducing-scientific-results-across-accelerators"
F = "mpi-study"
REV = "6a04b74abd42f9c0bf408c842d1a7f1f640e82bc"


def require(ok, message):
    if not ok:
        raise ValueError(message)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def check_manifest(roots):
    entries = (HERE/"manifest.txt").read_text(encoding="ascii").splitlines()
    require(len(entries)==45,"unexpected manifest length")
    for entry in entries:
        expected, name = entry.split("  ", 1)
        project, path = name.split("/", 1)
        data = (roots[project]/path).read_bytes()
        if not path.endswith(".f32"):
            data = data.replace(b"\r\n", b"\n")
        require(digest(data)==expected, "archive mismatch: "+name)
    print("PASS 45 archived files matched SHA-256 (LF text, unchanged binary inputs)")


def execute(root, *args):
    cmd = [sys.executable,"-B", *map(str,args)]
    env = dict(os.environ, OPENBLAS_NUM_THREADS="1")
    subprocess.run(cmd, cwd=root, env=env, check=True, stdout=subprocess.DEVNULL)


def rows(path):
    with path.open(encoding="utf8",newline="") as f:
        return list(csv.DictReader(f))


def compare(new, prior, label):
    data = new.read_bytes()
    require(data==prior.read_bytes(), "changed output: "+label)
    print("PASS identical",label,"rows",len(rows(new)))
    print("SHA-256",digest(data))


def replay(p,f,tmp):
    print("32P  Reproducing Scientific Results Across Accelerators")
    execute(p,"scripts/order_test.py","--out",tmp/"orders.csv")
    execute(p,"scripts/audit.py","results/opencl","results/cpu","results/fortran",
            "--out",tmp/"p.csv")
    compare(tmp/"orders.csv",p/"results/orders.csv","32P/results/orders.csv")
    compare(tmp/"p.csv",p/"results/summary.csv","32P/results/summary.csv")
    data = rows(tmp/"p.csv")
    n = sum(int(d["samples"]) for d in data)
    checks = sum(int(d["launches"]) for d in data)
    require((n,checks)==(945,45),"32P sample count")
    require(all(d["bit_match"]==d["arithmetic_pass"]=="True" for d in data),
            "32P numerical checks")
    require(all((d["case"]=="balanced")== (d["signal_pass"]=="False")
                for d in data),"32P signal checks")
    balanced = next(d for d in rows(tmp/"orders.csv") if d["case"]=="balanced")
    a,b,w = [float(balanced[k]) for k in ("exact","tree","wide")]
    require(w==a and abs(b-a)/abs(a)==0.25,"32P balanced result")
    print("PASS",n,"timing samples and",checks,"final-output checks")
    print("Balanced signal:",a,"fixed tree:",b,"wide integer:",w)
    print("The 25% relative error still fails the 1% signal test on all three backends.")
    print("32F  Can Exascale Algorithms Spend Less on Communication?")
    inputs = ["results/"+s+".csv" for s in ("shm","tcp","shm_repeat","tcp_repeat","guest")]
    execute(f,"scripts/verify.py","--csv",*inputs)
    execute(f,"scripts/analyze.py",*inputs,"--out",tmp/"f")
    for name in ("summary.csv","projections.csv"):
        compare(tmp/"f"/name, f/"results"/name, "32F/results/"+name)
    counts = [len(rows(f/i)) for i in inputs]
    require(counts==[768,384,160,160,32],"32F solve counts")
    transcript = (f/"replay/session.log").read_text(encoding="utf8").splitlines()
    guest = (f/"results/guest.csv").read_text(encoding="utf8").splitlines()
    actual = [line[4:] for line in transcript if line.startswith(("[1] ranks,", "[1] 2,2,64,64,"))]
    require(actual==guest and "[1] SOLVER_EXIT 0" in transcript
            and "[2] PROXY_EXIT 0" in transcript,"32F guest serial transcript")
    print("PASS",sum(counts),"solves,",sum(counts)//4,"paired trials and all 32 virtual guest rows")
    for d in rows(tmp/"f/summary.csv"):
        if d["run"]=="guest" and int(d["s"]) in (1,8):
            print("Guest pair: depth {s}, {messages} sends, {bytes} bytes, {steps} iterations,"
                  " median {t:.3f} ms".format(**d,t=float(d["median_ms"])))
    print("No new device timings. Projections remain hypothetical.")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--accel",type=Path,default=HERE.parents[1]/P)
    ap.add_argument("--mpi",type=Path,default=HERE.parents[1]/F)
    args=ap.parse_args()
    p,f=args.accel.resolve(),args.mpi.resolve()
    print("Baseline revision",REV)
    print("Python", platform.python_version(), "NumPy", np.__version__)
    check_manifest({P:p,F:f})
    with tempfile.TemporaryDirectory(dir=HERE) as folder:
        replay(p,f,Path(folder))


if __name__=="__main__":
    main()
