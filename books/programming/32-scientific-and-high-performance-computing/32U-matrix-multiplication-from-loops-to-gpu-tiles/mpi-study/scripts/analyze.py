#!/usr/bin/env python3
"""Summarize paired trials and write a separate, explicitly hypothetical model."""
import argparse
import csv
from collections import defaultdict
from math import ceil, log2
from pathlib import Path
from statistics import median, quantiles
from verify import audit, WIDTHS

def save(path, records):
    with path.open("w",encoding="utf-8",newline="") as f:
        writer = csv.DictWriter(f,fieldnames=records[0].keys(),lineterminator="\n")
        writer.writeheader()
        writer.writerows(records)

def summarize(path):
    cases = defaultdict(dict)
    for r in audit(path.read_text(encoding="utf-8-sig")):
        key = tuple(r[x] for x in ("ranks","hosts","rows","cols"))
        cases[key][r["trial"],r["s"]] = r
    for (p,n,h,w), data in cases.items():
        trials = sorted({t for t,s in data})
        for s in WIDTHS:
            x = data[trials[0],s]
            times = [1000*data[t,s]["seconds"] for t in trials]
            base = [1000*data[t,1]["seconds"] for t in trials]
            ratios = [a/b for a,b in zip(base,times)]
            def spread(series):
                if len(series)==1:
                    return [series[0]]*3
                return quantiles(series,n=4,method="inclusive")
            low,_,high = spread(times)
            rlow,_,rhigh = spread(ratios)
            yield dict(run=path.stem,ranks=p,hosts=n,rows=h,cols=w,s=s,
                       trials=len(trials),steps=x["iterations"],residual=x["residual"],
                       messages=x["messages"],bytes=x["bytes"],updates=x["updates"],
                       extra_pct=100*(p-1)*(s-1)/h,median_ms=median(times),
                       q1_ms=low,q3_ms=high,median_ratio=median(ratios),
                       q1_ratio=rlow,q3_ratio=rhigh,wins=sum(z>1 for z in ratios))

def model(p, s, alpha_us, h=8192, w=256, k=88, rate=5e9, g=1e-9, check=2e-9):
    """Illustrative strong scaling. One effective halo startup per round.
    Up to two serialized child transfers per level and direction in the tree.
    Time per unit is expressed in seconds, bytes are decimal.
    """
    assert p>=3 and h%p==0 and h//p>=s and k%8==0 and 8%s==0
    a = alpha_us*1e-6
    row = 8*(w+2)
    c = k//8
    sides = 2*(p-1)
    stencil = k*w*(h//p+s-1)*g
    halo = (k//s)*(a + 2*s*row/rate)
    monitor = c*(w*(h//p)*check + a + 2*row/rate)
    tree = c*4*ceil(log2(p))*(a+8/rate)
    return dict(scenario="projection",ranks=p,rows=h,cols=w,s=s,steps=k,
                alpha_us=alpha_us,GB_s=rate/1e9,ns_update=g*1e9,ns_residual=check*1e9,
                messages=sides*(k//s+2*c),bytes=sides*((k+c)*row+8*c),
                compute_ms=stencil*1e3,halo_ms=halo*1e3,monitor_ms=monitor*1e3,
                tree_ms=tree*1e3,total_ms=1e3*(stencil+halo+monitor+tree))

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("csv", type=Path,nargs="+")
    ap.add_argument("--out",type=Path,default=Path("results"))
    args=ap.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    measured=[rec for path in args.csv for rec in summarize(path)]
    save(args.out/"summary.csv",measured)
    save(args.out/"projections.csv",[model(p,s,a) for a in (0.5,5.0)
                                    for p in (64,256,1024) for s in WIDTHS])
    for x in measured:
        print("{run:8} {ranks} {rows:3}x{cols:4} s={s} {median_ms:9.3f} ms  "
              "paired {median_ratio:.3f} [{q1_ratio:.3f}, {q3_ratio:.3f}]  "
              "{wins}/{trials}".format(**x))

if __name__ == "__main__":
    main()
