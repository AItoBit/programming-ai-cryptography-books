"""Rebuild the summary, verifying frozen inputs, code hashes and numerical outputs."""
from pathlib import Path
from statistics import median, quantiles
import argparse
import csv
import math
import json
from reference import (ROOT,CASES,verify_inputs,expected,assess,load,sha,
                       CELL_TOL,MASS_TOL,SIGNAL_TOL)

def require(ok,what):
    if not ok: raise ValueError(what)

def read_csv(path):
    with path.open(encoding="utf8",newline="") as f:
        return list(csv.DictReader(f))

def summary(folder,ref):
    env=json.loads((folder/"environment.json").read_text(encoding="utf8"))
    backend=env["backend"]
    require(env["warmups"]==3 and env["trials"]>0 and env["launches"]>0,"wrong design")
    require(env["tolerances"]==dict(cell_max=CELL_TOL,mass_error=MASS_TOL,
                                    signal_relative=SIGNAL_TOL),"thresholds changed")
    for src,digest in env["sources"].items():
        require(sha((ROOT/"src"/src).read_bytes())==digest,src+" differs from measured source")
    samples=read_csv(folder/"times.csv")
    checks=read_csv(folder/"checks.csv")
    L,T=env["launches"],env["trials"]
    require(len(samples)==L*T*len(CASES) and len(checks)==L*len(CASES),"record count")
    for x in samples+checks:
        require(x["backend"]==backend and x["case"] in CASES,"unknown backend or case")
        pos=(list(CASES).index(x["case"])-int(x["launch"])+1)%len(CASES)+1
        require(int(x["position"])==pos,"wrong case order")
    for case,(x,r) in ref.items():
        series=[]
        for batch in range(1,L+1):
            def here(z):
                return z["case"]==case and int(z["launch"])==batch
            group=[z for z in samples if here(z)]
            require([int(z["trial"]) for z in group]==list(range(1,T+1)),"trial index")
            times=[float(z["total_ms"]) for z in group]
            require(all(math.isfinite(t) and t>0 for t in times),"invalid time")
            series.append(times)
            recorded=[z for z in checks if here(z)]
            require(len(recorded)==1,"check count")
            d=recorded[0]
            require(d["input_sha256"]==sha(x.tobytes()),"wrong input")
            # A differing final buffer is preserved by measure.py. Re-analyze
            # the bytes, so even mismatches are auditable.
            if d["output_sha256"]!=r["output_sha256"]:
                raw=(folder/f"{case}-{batch}.out").read_bytes()
                mismatch=assess(x,raw)
                require(d["output_sha256"]==mismatch["output_sha256"],"unverified output")
                raise ValueError(f"{case}, launch {batch}: bitwise difference {mismatch}")
            for name,value in r.items():
                if isinstance(value,float):
                    require(math.isclose(float(d[name]),value,rel_tol=1e-12,abs_tol=1e-18),name)
                else:
                    require(str(value)==d[name],name)
        times=[t for batch in series for t in batch]
        lo,hi=(quantiles(times,n=4,method="inclusive")[::2] if len(times)>1
               else (times[0],times[0]))
        batchmed=[median(g) for g in series]
        yield dict(backend=backend,case=case,launches=L,samples=len(times),
                   total_ms=math.fsum(times),median_ms=median(times),p25_ms=lo,p75_ms=hi,
                   min_launch_median_ms=min(batchmed),max_launch_median_ms=max(batchmed),
                   **r)

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("directories",type=Path,nargs="+")
    ap.add_argument("--out",type=Path,help="new CSV file for this set of runs")
    opts=ap.parse_args()
    verify_inputs()
    ref={}
    for name in CASES:
        x=load(name)
        ref[name]=x,assess(x,expected(x))
    items=[]
    for d in opts.directories:
        for r in summary(d,ref):
            print(d.name,r["case"],f'{r["samples"]} samples',
                  *(f'{r[k]:.7g}' for k in ["median_ms","p25_ms","p75_ms","total_ms",
                                            "min_launch_median_ms","max_launch_median_ms"]),
                  "signal",r["signal_pass"])
            items.append(dict(series=d.name,**r))
    if opts.out:
        with opts.out.open("x",encoding="utf8",newline="") as f:
            w=csv.DictWriter(f,fieldnames=items[0].keys(),lineterminator="\n")
            w.writeheader()
            w.writerows(items)

if __name__=="__main__":
    main()
