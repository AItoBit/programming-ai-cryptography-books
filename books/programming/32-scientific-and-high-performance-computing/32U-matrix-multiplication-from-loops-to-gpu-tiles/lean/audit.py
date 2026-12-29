"""Build the project and check every named theorem against Lean's axiom report."""
from pathlib import Path
from decimal import Decimal, getcontext
import ast, csv
import subprocess, re, sys
root = Path(__file__).resolve().parent

def run(args,source=None):
    p=subprocess.run(args,input=source,cwd=root,encoding="utf-8",capture_output=True)
    if p.returncode:
        sys.exit(p.stdout+p.stderr)
    return p.stdout

def require(test,reason):
    if not test: sys.exit(str(reason))

run(["lake","build"])
print(run(["lake","env","lean","--version"]).strip())
print(run(["lake","env","lean","--run","Main.lean"]).strip())
names=[]
for path in sorted((root/"Series32").glob("*.lean")):
    source=path.read_text(encoding="utf-8-sig")
    require(not re.search(r'\b(?:admit|sorry|axiom|native_decide)\b',source),path)
    ns=re.findall(r'^namespace ([\w.]+)',source,re.M)
    require(ns==["Series32."+path.stem],path)
    decls=re.findall(r"^(?:theorem|lemma) ([\w']+)",source,re.M)
    require(decls,path)
    names.extend(ns[0]+"."+d for d in decls)
src="import Series32\n"+"".join("#print axioms "+q+"\n" for q in names)
lines=run(["lake","env","lean","--stdin"],src).splitlines()
require(len(lines)==len(names),"Unexpected or missing Lean output")
for q,line in zip(names,lines):
    require(line.startswith("'"+q+"' "),line)
    if "does not depend on any axioms" not in line:
        found=re.search(r"depends on axioms: \[(.*?)\]",line)
        require(found and set(found[1].split(", "))<={"propext","Quot.sound","Classical.choice"},line)
    print(line)
print("PASS",len(names),"named theorems checked with Lean")

# Compare the inputs to the finite calculations with original files.
# This step is an external data check. It is separate from kernel checking.
getcontext().prec=55
def rows(rel):
    with (root.parent/rel).open(newline="",encoding="utf-8-sig") as handle:
        return list(csv.DictReader(handle))

def values(file,key):
    src=(root/"Series32"/(file+".lean")).read_text(encoding="utf8")
    raw=src.split("def "+key+" ",1)[1].split(":=",1)[1].split("]",1)[0].strip()+"]"
    return ast.literal_eval(raw)

events=rows("code/opencl/evidence/events.csv")
require(len(events)==280,"Wrong event count")
for tag,key in [("naive","direct"),("tiled","shared")]:
    observed=[]
    for i in range(7):
        batch=[r for r in events if r["kernel"]==tag and int(r["sample"])==i]
        require([int(r["launch"]) for r in batch]==list(range(20)),(tag,i))
        observed.append(int(batch[-1]["end_ns"])-int(batch[0]["start_ns"]))
    require(observed==values("Evidence",key),("Batch mismatch",tag))
records=rows("32M-heat/results/rank_times.csv")
times=[]
for i in range(1,10):
    trial=[r for r in records if r["p"]=="4" and int(r["trial"])==i]
    require(len(trial)==4,("Rank count",i))
    times.append(round(max(Decimal(r["total_ms"]) for r in trial)*10000))
require(times==values("HeatExercises","totals"),"Heat times differ")
trace=[r for r in rows("32D-mixed/results/trace.csv") if r["p"]=="22" and r["method"]=="mixed"]
require([int(r["step"]) for r in trace]==list(range(9)),"Trace order")
ticks=[tuple(Decimal(r[k])*10**32 for k in ("audit_residual","forward_error")) for r in trace]
require(ticks==values("Budgets","trace"),"Trace mismatch")
print("PASS Lean inputs match 280 OpenCL events, 9 heat trials and 9 refinement steps")
