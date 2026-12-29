#!/usr/bin/env python3
"""Launch all widths together and retain the complete CSV including slow trials."""
from argparse import ArgumentParser
from pathlib import Path
import os
import shlex
import subprocess
import sys
from verify import audit

def main():
    ap = ArgumentParser(description=__doc__)
    ap.add_argument("--exe", required=True, type=Path)
    ap.add_argument("--launcher", default="mpiexec -n {n}")
    ap.add_argument("--ranks", type=int, nargs="+", default=[2, 4])
    ap.add_argument("--grids", nargs="+", default=["64x64","64x256","64x1024","64x4096",
                                                   "32x4096","512x512"])
    ap.add_argument("--trials", type=int, default=16)
    ap.add_argument("--min-hosts", type=int, default=1,
                    help="require this many different MPI processor names")
    ap.add_argument("--out", required=True, type=Path)
    args = ap.parse_args()
    launch = shlex.split(args.launcher, posix=(os.name != "nt"))
    if "{n}" not in args.launcher:
        ap.error("use {n} for the number of MPI ranks")
    if args.trials < 1 or args.trials % 4:
        ap.error("use complete blocks of four trials")
    if len(set(args.grids))!=len(args.grids) or len(set(args.ranks))!=len(args.ranks):
        ap.error("duplicate grid or process count")
    args.out.parent.mkdir(parents=True, exist_ok=True)
    with args.out.open("x", encoding="ascii", newline="") as f:
        first = True
        for p in args.ranks:
            for grid in args.grids:
                h,w = map(int,grid.lower().split("x"))
                cmd = [x.strip('"').replace("{n}", str(p)) for x in launch]
                cmd.extend([str(args.exe.resolve()),str(h),str(w),str(args.trials)])
                print(f"Launching {p} ranks, {h} x {w}", file=sys.stderr, flush=True)
                log = subprocess.run(cmd, check=True, text=True, stdout=subprocess.PIPE)
                rows = audit(log.stdout)
                if len(rows)!=4*args.trials or any(
                        (d["ranks"],d["rows"],d["cols"])!=(p,h,w)
                        or d["hosts"] < args.min_hosts for d in rows):
                    raise RuntimeError("wrong placement, problem or sample count")
                lines = log.stdout.strip().splitlines()
                f.write("\n".join(lines[0 if first else 1:])+"\n")
                f.flush()
                first = False
    print(f"Saved {args.out}",file=sys.stderr)

if __name__ == "__main__":
    main()
