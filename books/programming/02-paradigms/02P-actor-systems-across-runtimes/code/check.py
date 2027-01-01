"""Verify delivered effects and summarize only actual retry timing samples."""
import argparse
import csv
from pathlib import Path
from statistics import median


def expected(mode, policy):
    tries = 1 if mode == "clean" else 2
    offers = 2 if mode == "crash_after" else 1
    suppressed = 1 if offers == 2 and policy == "dedup" else 0
    applied = offers - suppressed
    return tries,offers,applied,applied-1,suppressed


def load(path, cases, n):
    seen = {}
    with path.open(newline="") as f:
        for row in csv.reader(f):
            mode, policy, rep, *values = row
            rep = int(rep)
            a = tuple(map(int,values))
            assert (mode,policy) in cases and 1 <= rep <= n
            assert a[:-1] == expected(mode,policy),(path,mode,policy,rep,a)
            assert (a[-1] == 0 if mode=="clean" else a[-1] > 0)
            key = mode,policy,rep
            assert key not in seen
            seen[key]=a[-1]
    assert set(seen)=={(*case,i) for case in cases for i in range(1,n+1)}
    return seen


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("fixtures",type=Path)
    p.add_argument("raw",type=Path)
    p.add_argument("report",type=Path)
    p.add_argument("--repetitions",type=int,default=25)
    a=p.parse_args()
    cases=[tuple(x.split()) for x in a.fixtures.read_text().splitlines()]
    with a.report.open("w",newline="") as f:
        w=csv.writer(f,lineterminator="\n")
        w.writerow(["runtime","scenario","policy","attempts","offers","applied","duplicates","suppressed",
                    "retry_samples","min_recovery_ns","median_recovery_ns","max_recovery_ns"])
        for runtime in ("erlang","elixir","go"):
            seen=load(a.raw/(runtime+".csv"),cases,a.repetitions)
            for mode,policy in cases:
                samples=[value for (m,p,_),value in seen.items() if (m,p)==(mode,policy) and value>0]
                distribution=[min(samples),median(samples),max(samples)] if samples else ["","",""]
                w.writerow([runtime,mode,policy,*expected(mode,policy),len(samples),*distribution])
    print(f"{3*len(cases)*a.repetitions} trials match the logical contract; complete raw durations kept.")


if __name__=="__main__":
    main()
