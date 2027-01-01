"""Exhaustively check plan contents and combine retained CPU time samples."""
import argparse
import csv
from itertools import permutations
from pathlib import Path

from planner import read


def legal(plan, cap, sizes, deps):
    completed=set()
    for i in plan:
        later=set(range(len(sizes)))-completed
        required={j for j in later if deps[i] & (1<<j)}
        footprint=sum(sizes[j] for j in completed if any(deps[x] & (1<<j) for x in later))
        if required or footprint+sizes[i]>cap:
            return False
        completed.add(i)
    return True


def observed(file):
    rows,times={},[]
    for line in file.read_text().splitlines():
        kind,_,tail=line.partition(",")
        if kind=="ROW":
            ident,suffix=tail.split(",",1)
            assert int(ident) not in rows
            rows[int(ident)] = [tuple(map(int,s.split(":"))) if s!="-" else ()
                               for s in suffix.split("|")] if suffix else []
        if kind=="TIME":
            rep,ns=map(int,tail.split(","))
            assert rep==len(times)+1 and ns>=0
            times.append(ns)
    assert len(times)==7
    return rows,times


def main():
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument("fixture",type=Path)
    a.add_argument("observations",type=Path)
    a.add_argument("out",type=Path)
    p=a.parse_args()
    p.out.mkdir(parents=True,exist_ok=True)
    graphs=list(read(p.fixture))
    expect={i:[t for t in permutations(range(len(size))) if legal(t,cap,size,deps)]
            for i,cap,size,deps in graphs}
    variants={}
    with (p.out/"cpu-samples.csv").open("w",newline="") as f:
        w=csv.writer(f,lineterminator="\n")
        w.writerow(["implementation","solver","rep","process_cpu_ns"])
        for runtime in ("python","prolog"):
            for mode in ("exact","first","greedy"):
                res,timings=observed(p.observations/(runtime+"-"+mode+".csv"))
                assert res.keys()==expect.keys()
                variants[runtime,mode]=res
                if mode=="exact":
                    assert res==expect
                elif mode=="first":
                    assert res=={i:orders[:1] for i,orders in expect.items()}
                else:
                    assert all(len(p)<=1 and all(x in expect[i] for x in p) for i,p in res.items())
                w.writerows([runtime,mode,n,t] for n,t in enumerate(timings,1))
    assert variants["python","greedy"]==variants["prolog","greedy"]
    baseline=variants["python","greedy"]
    assert (0,2,1,3) in expect[0] and baseline[0]==[]
    assert baseline[1]==[(0,2,1,3)] and not expect[2] and not expect[3]
    assert expect[4]==[(0,)] and not expect[5] and expect[7]==[()]
    for low,high in ((0,8),(8,44)):
        keys=range(low,high)
        print(f"cases {low}..{high-1}: {sum(bool(expect[i]) for i in keys)} exact feasible, "
              f"{sum(bool(baseline[i]) for i in keys)} greedy feasible, "
              f"{sum(len(expect[i]) for i in keys)} complete plans")
    canonical=[f"{i},"+"|".join(":".join(map(str,x)) or "-" for x in expect[i]) for i in expect]
    (p.out/"expected-complete.csv").write_text("\n".join(canonical)+"\n")


if __name__=="__main__":
    main()
