"""Compile in a temporary directory, validate exact sums, and collect paired timings."""
import csv
import json
import os
import platform
import random
import sqlite3
import statistics
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
from time import perf_counter_ns

HERE=Path(__file__).resolve().parent
statements = {}
for line in (HERE/"queries.sql").read_text().splitlines():
    if line.startswith("-- "):
        label=line[3:]
    else:
        statements[label]=line
SCAN,GROUP,SCHEMA=(statements[x] for x in ("scan","group","schema"))
SIZES=(4096,1048576)
CUTOFFS=(0,49,97)
def facts(n):
    for i in range(n):
        yield ((37*i+11)%97,(19*i+5)%101,i,i+1,i+2,i+3)

def reference(n,cutoff):
    counts=[0]*8
    for k,v,*_ in facts(n):
        if k<cutoff:
            counts[k%8]+=v
    return {"group":counts,"scan":[sum(counts)]+[0]*7}

def cli(tool,location,multiple):
    a=[os.environ.get(tool,"c++" if tool=="CXX" else "rustc"),*multiple]
    subprocess.run(a,check=True,cwd=location)
    return a[0]

def report(out):
    out.mkdir(parents=True,exist_ok=True)
    with TemporaryDirectory() as tmp:
        root=Path(tmp)
        gcc=cli("CXX",root,["-std=c++20","-O3","-DNDEBUG","-Wall","-Wextra","-Werror",str(HERE/"query.cpp"),"-o","cpp"])
        rustc=cli("RUSTC",root,["--edition=2021","-C","opt-level=3","-D","warnings",str(HERE/"query.rs"),"-o","rust"])
        cpu=next((l.partition(":")[2].strip() for l in Path("/proc/cpuinfo").read_text().splitlines() if "model name" in l),"See CPU info")
        meta={"architecture":platform.machine(),"cpu_model":cpu,"platform":platform.platform(),"compiler_cpp":subprocess.check_output([gcc,"--version"],text=True).splitlines()[0],"compiler_rust":subprocess.check_output([rustc,"--version"],text=True).strip(),"sqlite":sqlite3.sqlite_version,"python":platform.python_version()}
        (out/"environment.json").write_text(json.dumps(meta,indent=2)+"\n")
        (out/"cpuinfo.txt").write_text("\n\n".join(Path("/proc/cpuinfo").read_text().split("\n\n")[:1])+"\n")
        measured=[]
        sql=[]
        with sqlite3.connect(":memory:") as db:
            db.execute(SCHEMA)
            plans={k:[r[3] for r in db.execute("EXPLAIN QUERY PLAN "+q,(49,))] for k,q in (("scan",SCAN),("group",GROUP))}
            assert all(any("SCAN facts" in step for step in p) for p in plans.values())
            (out/"plans.json").write_text(json.dumps(plans,indent=2)+"\n")
            for n in SIZES:
                db.execute("DELETE FROM facts")
                db.executemany("INSERT INTO facts VALUES(?,?,?,?,?,?)",facts(n))
                for cutoff in CUTOFFS:
                    expected=reference(n,cutoff)
                    for language in ("cpp","rust"):
                        rows=subprocess.check_output([str(root/language),str(n),str(cutoff)],text=True).splitlines()
                        assert len(rows)==60
                        for row in rows:
                            op,pair,order,layout,ns,*values=row.split(",")
                            assert list(map(int,values))==expected[op],(language,n,cutoff,row)
                            measured.append([language,n,cutoff,op,int(pair),int(order),layout,int(ns)])
                    for operation,query in (("scan",SCAN),("group",GROUP)):
                        for p in range(17):
                            started=perf_counter_ns()
                            received=list(db.execute(query,(cutoff,)))
                            ns=perf_counter_ns()-started
                            got=[0]*8
                            if operation=="scan": got[0]=received[0][0]
                            else:
                                for k,v in received: got[k]=v
                            assert got==expected[operation],(operation,got)
                            if p>=2: sql.append([n,cutoff,operation,p-1,ns])
        for target,header,values in (
            ("native.csv",("language","rows","cutoff","operation","pair","order","layout","ns"),measured),
            ("sql.csv",("rows","cutoff","operation","sample","ns"),sql)):
            with (out/target).open("w",newline="") as f:
                w=csv.writer(f);w.writerow(header);w.writerows(values)
        rng=random.Random(5215)
        with (out/"paired_intervals.csv").open("w",newline="") as f:
            w=csv.writer(f);w.writerow(("language","rows","cutoff","operation","pairs","median_ns","p025_ns","p975_ns"))
            for language in ("cpp","rust"):
                for n in SIZES:
                    for cutoff in CUTOFFS:
                        for op in ("scan","group"):
                            rs=[x for x in measured if x[:4]==[language,n,cutoff,op]]
                            diffs=[]
                            for p in range(1,16):
                                sides={x[6]:x[7] for x in rs if x[4]==p}
                                diffs.append(sides["column"]-sides["row"])
                            boot=sorted(statistics.median(rng.choices(diffs,k=15)) for _ in range(2000))
                            w.writerow((language,n,cutoff,op,15,statistics.median(diffs),boot[50],boot[1949]))
        print(meta["architecture"],len(measured),"native checked observations;",len(sql),"SQLite checked observations")

if __name__=="__main__":
    report(Path(sys.argv[1]))

