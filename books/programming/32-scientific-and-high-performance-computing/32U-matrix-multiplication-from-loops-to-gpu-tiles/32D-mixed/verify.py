"""Check the archived CSV files independently using exact rational arithmetic."""
from csv import DictReader
from fractions import Fraction as Q
from math import isclose, sqrt
from pathlib import Path
from struct import pack, unpack
from sys import argv

ROOT = Path(argv[1]) if len(argv) == 2 else Path(__file__).parent/"results"
N = 16
POWER = (0, 4, 8, 12, 16, 18, 20, 22, 24, 25, 30, 46)
V = [1 if i % 2 == 0 else -1 for i in range(N)]

def read(name):
    with (ROOT/name).open(newline="", encoding="ascii") as f:
        return list(DictReader(f))

def check(ok, label):
    if not ok:
        raise ValueError(label)

def equal(value, target, label):
    check(isclose(float(value),target,rel_tol=1e-14,abs_tol=0.0),label)

def f32(x):
    return Q(unpack("f",pack("f",float(x)))[0])

def ratio(a,b):
    return sqrt(float(sum(t*t for t in a)/sum(t*t for t in b)))

def main():
    summary=read("summary.csv")
    check(tuple(int(x["p"]) for x in summary)==POWER,"powers or row count")
    trace=read("trace.csv")
    vectors=read("vectors.csv")
    idx=pos=0
    for s in summary:
        p=int(s["p"])
        tau=Q(1,2**p)
        check(int(s["kappa2"])==2**p,"condition number")
        a=(1-tau)/N
        small=f32(1-a)-(N-1)*f32(a)
        check(Q(float(s["lambda32"]))==small,"FP32 eigenvalue")
        if not small:
            check(s["mixed_stop"]==s["low_stop"]=="rank_loss","rank loss")
            continue
        for kind in ("low","mixed"):
            last=int(s[kind+"_steps"])
            for k in range(last+1):
                t=trace[idx]
                idx+=1
                check((int(t["p"]),t["method"],int(t["step"]))==(p,kind,k),"trace order")
                if k==0:
                    equal(t["audit_residual"],float(s["initial_residual"]),"start residual")
                    equal(t["forward_error"],float(s["initial_error"]),"start error")
                if k==last:
                    equal(t["audit_residual"],float(s[kind+"_residual"]),"last residual")
                    equal(t["forward_error"],float(s[kind+"_error"]),"last error")
                    passed=float(t["audit_residual"])<=1e-12 and float(t["forward_error"])<=1e-9
                    check(passed==(s[kind+"_stop"]=="budget"),"budget decision")
                if kind=="low":
                    continue
                rows=vectors[pos:pos+N]
                pos+=N
                check(len(rows)==N,"truncated vector")
                for i,r in enumerate(rows,1):
                    check((int(r["p"]),int(r["step"]),int(r["row"]))==(p,k,i),"vector order")
                x=[Q(float(r["x"])) for r in rows]
                rhs=[z+tau for z in V]
                # Rank-one identity is independent of Julia's dense dot products.
                mean_term=a*sum(x)
                residual=[b-u+mean_term for b,u in zip(rhs,x)]
                target=[z+1 for z in V]
                equal(t["audit_residual"],ratio(residual,rhs),"rational residual")
                equal(t["forward_error"],ratio([u-v for u,v in zip(x,target)],target),
                      "rational solution error")
                for i,row in enumerate(rows):
                    dot=0.0
                    for j,z in enumerate(x):
                        dot+=float(int(i==j)-a)*float(z)
                    check(float(row["residual64"])==float(rhs[i])-dot,"FP64 residual")
    check(idx==len(trace) and pos==len(vectors),"unexpected extra rows")
    probes=read("probe.csv")
    check(tuple(int(r["p"]) for r in probes)==(12,24,46),"probe coverage")
    for r in probes:
        tau=2.0**(-int(r["p"]))
        equal(r["residual"],tau/sqrt(1+tau*tau),"probe residual")
        equal(r["error"],1/sqrt(2),"probe error")
    print("PASS",len(summary),"systems,",idx,"trace steps,",pos//N,
          "mixed iterates and",len(probes),"probes")

if __name__=="__main__":
    main()
