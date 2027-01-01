"""Exact and greedy scheduling for serial tensor-liveness workloads."""
import argparse
from pathlib import Path
import re
from time import process_time_ns

LINE = re.compile(r"graph\((\d+),(\d+),\[([0-9,]*)\],\[([0-9,]*)\]\)\.")


def read(path):
    for line in path.read_text().splitlines():
        m=LINE.fullmatch(line)
        if not m: raise ValueError("invalid term")
        gid,cap=int(m[1]),int(m[2])
        size,needs=[tuple(map(int,t.split(","))) if t else () for t in m.group(3,4)]
        if len(size)!=len(needs) or len(size)>8 or cap>1000000 or not all(1<=x<=1000000 for x in size):
            raise ValueError("graph outside size bounds")
        if any(x >= 1<<len(size) for x in needs):
            raise ValueError("dependency outside graph")
        yield gid,cap,size,needs


def choices(cap,sizes,needs,done):
    remaining=[i for i in range(len(sizes)) if not done & (1<<i)]
    live=sum(sizes[j] for j in range(len(sizes))
             if done & (1<<j) and any(needs[k] & (1<<j) for k in remaining))
    return [i for i in remaining if needs[i] & done == needs[i] and live+sizes[i]<=cap]


def exact(cap,sizes,needs,done=0):
    if done == (1<<len(sizes))-1:
        yield ()
    else:
        for i in choices(cap,sizes,needs,done):
            for tail in exact(cap,sizes,needs,done | (1<<i)):
                yield (i,*tail)


def first(cap,sizes,needs):
    result=next(exact(cap,sizes,needs),None)
    return [] if result is None else [result]


def greedy(cap,sizes,needs):
    done=0
    order=[]
    for _ in sizes:
        ready=choices(cap,sizes,needs,done)
        if not ready: return []
        first=ready[0]
        order.append(first)
        done |= 1<<first
    return [tuple(order)]


def encode(paths):
    return "|".join(":".join(map(str,p)) if p else "-" for p in paths)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("fixture",type=Path)
    p.add_argument("mode",choices=("exact","first","greedy"))
    p.add_argument("repeats",type=int)
    a=p.parse_args()
    if not 1<=a.repeats<=50: p.error("invalid repeat count")
    graphs=list(read(a.fixture))
    method={"exact":exact,"first":first,"greedy":greedy}[a.mode]
    for rep in range(a.repeats):
        start=process_time_ns()
        data=[(gid,list(method(cap,size,needs))) for gid,cap,size,needs in graphs]
        dt=process_time_ns()-start
        if rep==0:
            for gid,orders in data: print(f"ROW,{gid},{encode(orders)}")
        print(f"TIME,{rep+1},{dt}")


if __name__=="__main__":
    main()
