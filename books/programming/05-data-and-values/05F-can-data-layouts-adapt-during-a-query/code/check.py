"""Executable model, oracle and phase benchmark."""
import csv
from functools import lru_cache
import statistics
import subprocess
import sys
from pathlib import Path
from time import perf_counter_ns

ROOT=Path(__file__).resolve().parent.parent

def build(n):
    return [tuple((17*i+31*j+3)%101 for j in range(6)) for i in range(n)]

def to_columns(rows):
    return tuple(tuple(row[j] for row in rows) for j in range(6))

def to_rows(columns):
    return list(zip(*columns))

def query(read,n,narrow,seed):
    if narrow:
        return sum(v for i in range(n) if ((v:=read(i,0))+seed)%7<3)
    if n==0:
        return 0
    return sum(read((i*29023+seed*953)%n,j) for i in range(n//8+1) for j in range(6))

@lru_cache(maxsize=1024)
def oracle_one(n,phase,seed):
    # Closed-form coordinate generator independent of either representation.
    if phase=="narrow":
        return sum(v for i in range(n) if ((v:=(17*i+3)%101)+seed)%7<3)
    if n==0:
        return 0
    return sum((17*((i*29023+seed*953)%n)+31*j+3)%101
               for i in range(n//8+1) for j in range(6))

def oracle(n,phase,seed,horizon):
    return sum(oracle_one(n,phase,seed+q) for q in range(horizon))

def choose(overhead, saved, queries):
    return saved>0 and queries*saved>overhead

def chosen_replay(row, phase, seed, horizon, overhead, saved):
    column = to_columns(row)
    narrow = phase=="narrow"
    switched = choose(overhead,saved,horizon)
    if narrow==switched:
        target = to_columns(row) if switched else column
        get=lambda i,j:target[j][i]
    else:
        target=to_rows(column) if switched else row
        get=lambda i,j:target[i][j]
    return sum(query(get,len(row),narrow,seed+q) for q in range(horizon))

def python_trials(n):
    row=build(n)
    col=to_columns(row)
    assert to_rows(col)==row
    for narrow in (True,False):
        phase="narrow" if narrow else "wide"
        for pair in range(9):
            a=perf_counter_ns()
            converted=to_columns(row) if narrow else to_rows(col)
            elapsed=perf_counter_ns()-a
            assert converted==(col if narrow else row)
            yield ("convert",n,phase,pair,0,"switch",elapsed,0)
            for horizon in (1,4,16,64):
                for j in range(2):
                    switching=(pair+j)%2!=0
                    a=perf_counter_ns()
                    if switching:
                        if narrow:
                            target=to_columns(row)
                            get=lambda i,j:target[j][i]
                        else:
                            target=to_rows(col)
                            get=lambda i,j:target[i][j]
                    elif narrow:
                        get=lambda i,j:row[i][j]
                    else:
                        get=lambda i,j:col[j][i]
                    total=sum(query(get,n,narrow,pair+q) for q in range(horizon))
                    elapsed=perf_counter_ns()-a
                    yield ("phase",n,phase,pair,horizon,"switch" if switching else "static",elapsed,total)

def verify(rows,language):
    for kind,n,phase,pair,horizon,plan,elapsed,result in rows:
        if kind=="phase":
            assert result==oracle(n,phase,pair,horizon),(language,n,phase,pair,horizon)
    return rows

def parse_native(binary,n):
    lines=subprocess.check_output([binary,str(n)],text=True).splitlines()
    for row in csv.reader(lines):
        kind,n,phase,pair,horizon,plan,ns,out=row
        yield kind,int(n),phase,int(pair),int(horizon),plan,int(ns),int(out)

def main():
    binary=sys.argv[1]
    assert not choose(30,5,6) and choose(30,5,7)
    assert not choose(30,0,64) and not choose(30,-5,64)
    first=build(32)
    for phase in ("narrow","wide"):
        for steps in (0,6,7):
            assert chosen_replay(first,phase,0,steps,30,5)==oracle(32,phase,0,steps)
    cpp=subprocess.check_output([binary,"--policy"],text=True).strip()
    assert cpp=="retain,switch,retain,retain",cpp
    print("Both planners passed boundary decisions; Python executed six chosen fixtures.")
    saved=[]
    for lang,n,source in (("C++",0,parse_native(binary,0)),("C++",4096,parse_native(binary,4096)),
                          ("C++",262144,parse_native(binary,262144)),("Python",0,python_trials(0)),
                          ("Python",4096,python_trials(4096))):
        rows=verify(list(source),lang)
        assert len(rows)==162
        print(lang,n,len(rows),"observations, checksums verified",flush=True)
        saved.extend((lang,*row) for row in rows)
    with (ROOT/"data"/"samples.csv").open("w",newline="") as f:
        w=csv.writer(f);w.writerow(("language","kind","rows","phase","pair","queries","plan","ns","checksum"))
        w.writerows(saved)
    with (ROOT/"data"/"paired.csv").open("w",newline="") as f:
        w=csv.writer(f);w.writerow(("language","rows","phase","queries","median_switch_minus_static_ns","min_ns","max_ns"))
        for lang,n in [("C++",0),("C++",4096),("C++",262144),("Python",0),("Python",4096)]:
            for phase in ("narrow","wide"):
                for h in (1,4,16,64):
                    bucket=[row for row in saved if row[:4]==(lang,"phase",n,phase) and row[5]==h]
                    diff=[]
                    for i in range(9):
                        costs={x[6]:x[7] for x in bucket if x[4]==i}
                        diff.append(costs["switch"]-costs["static"])
                    w.writerow((lang,n,phase,h,statistics.median(diff),min(diff),max(diff)))
if __name__=="__main__":
    main()

