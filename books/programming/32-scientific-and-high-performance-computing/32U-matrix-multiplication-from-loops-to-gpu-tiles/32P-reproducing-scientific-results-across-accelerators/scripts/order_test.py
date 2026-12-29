"""An independent scalar audit and a change-of-order experiment.

This script uses the standard library. It rebuilds the binary output buffers
from input bytes with explicit single rounding, verifies their hashes against
the measurements and tries two other ways to sum the same rounded field.
"""
from pathlib import Path
import argparse
import csv
import hashlib
import json
import struct

ROOT=Path(__file__).resolve().parents[1]
F=struct.Struct("<f")
def single(x):
    return F.unpack(F.pack(x))[0]

def tree(a):
    while True:
        partial=[]
        for start in range(0,len(a),256):
            block=a[start:start+256]
            block.extend([0.]*(256-len(block)))
            while len(block)>1:
                half=len(block)//2
                block=[single(x+y) for x,y in zip(block[:half],block[half:])]
            partial.extend(block)
        if len(partial)==1:
            return partial[0]
        a=partial

def compute(raw,h,w):
    v=[z[0] for z in struct.iter_unpack("<f",raw)]
    if len(v)!=h*w: raise ValueError("shape mismatch")
    def at(i,j):
        return v[i*w+j] if 0<=i<h and 0<=j<w else 0.0
    y=[]
    left=0.0
    exact_ticks=0
    rounded_ticks=0
    for i in range(h):
        for j in range(w):
            # Count how many outputs receive a contribution from this input.
            degree=int(i>0)+int(i+1<h)+int(j>0)+int(j+1<w)
            exact_ticks+=(4+degree)*int(at(i,j)*(1<<23))
            ns=single(at(i-1,j)+at(i+1,j))
            we=single(at(i,j-1)+at(i,j+1))
            value=single(.5*at(i,j)+.125*single(ns+we))
            if not (value*(1<<26)).is_integer():
                raise ValueError("unexpected rounded field")
            rounded_ticks+=int(value*(1<<26))
            left=single(left+value)
            y.append(value)
    s=tree(y)
    out=struct.pack(f"<{len(y)+1}f",*y,s)
    return exact_ticks/(1<<26),s,left,rounded_ticks/(1<<26),out

def run():
    for case,spec in json.loads((ROOT/"data/manifest.json").read_text()).items():
        raw=(ROOT/"data"/(case+".f32")).read_bytes()
        if hashlib.sha256(raw).hexdigest()!=spec["sha256"]:
            raise ValueError("input changed")
        ref,t,left,wide,out=compute(raw,spec["rows"],spec["cols"])
        digest=hashlib.sha256(out).hexdigest()
        for b in ("opencl","cpu","fortran"):
            with (ROOT/"results"/b/"checks.csv").open() as f:
                rows=[r for r in csv.DictReader(f) if r["case"]==case]
            if len(rows)!=5 or not all(r["output_sha256"]==digest and
                    float(r["exact_sum"])==ref and float(r["left_sum"])==left and
                    float(r["field_delta"])==wide-ref for r in rows):
                raise ValueError((b,case,"independent validation failed"))
        yield dict(case=case,exact=ref,tree=t,left=left,wide=wide,tree_error=abs(t-ref),
                   left_error=abs(left-ref),wide_error=abs(wide-ref),tree_sha256=digest)

if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out",type=Path,help="new output CSV path")
    args=ap.parse_args()
    rows=list(run())
    for row in rows: print(row)
    if args.out:
        with args.out.open("x",newline="") as f:
            w=csv.DictWriter(f,fieldnames=rows[0].keys(),lineterminator="\n")
            w.writeheader()
            w.writerows(rows)
