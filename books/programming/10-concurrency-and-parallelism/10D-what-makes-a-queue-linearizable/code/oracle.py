import csv
import itertools
from pathlib import Path
import subprocess
import sys

binary, out = sys.argv[1], Path(sys.argv[2])
fixtures = {
    "empty": [], "lost": [(0,1,"E",7),(2,3,"D",None)],
    "overlap": [(0,5,"E",7),(1,6,"D",None)],
    "reorder": [(0,6,"E",2),(1,4,"E",1),(5,7,"D",1),(8,9,"D",2)],
    "fifo_violation": [(0,1,"E",1),(2,3,"E",2),(4,5,"D",2)],
    "duplicates": [(0,1,"E",7),(2,3,"E",7),(4,5,"D",7),(6,7,"D",7)],
    "equality": [(0,1,"E",7),(1,2,"D",None)],
}
for i,(ends,values) in enumerate(itertools.product(
        [(1,3,5,7),(7,5,3,7),(4,6,7,8),(2,4,6,8)],
        itertools.product([None,1,2],repeat=2))):
    fixtures[f"sweep_{i:03}"]=[
        (0,ends[0],"E",1),(1,ends[1],"E",2),
        (2,ends[2],"D",values[0]),(3,ends[3],"D",values[1])]

def legal(trace, ids):
    if sorted(ids)!=list(range(len(trace))): return False
    place={i:j for j,i in enumerate(ids)}
    if any(place[i]>=place[j] for i,a in enumerate(trace)
           for j,b in enumerate(trace) if a[1]<b[0]):
        return False
    live=[]
    for i in ids:
        _,_,op,value=trace[i]
        if op=="E":
            live.append(value)
        elif value != (live.pop(0) if live else None):
            return False
    return True

out.mkdir(exist_ok=True)
corpus = out/"histories.txt"
corpus.write_text("".join(f"{name}|"+ ";".join(f"{a}:{b}:{op}:{'-' if v is None else v}"
                    for a,b,op,v in trace)+"\n" for name,trace in fixtures.items()))
done=subprocess.run([binary,str(corpus)],check=True,text=True,capture_output=True,timeout=30)
rows=list(csv.DictReader(done.stdout.splitlines()))
assert len(rows)==len(fixtures) and {r["case"] for r in rows}==set(fixtures)
for row in rows:
    trace=fixtures[row["case"]]
    expected=any(legal(trace, order) for order in itertools.permutations(range(len(trace))))
    assert (row["decision"]=="accept")==expected, row
    if expected:
        witness=[int(s) for s in row["order"].split("+")] if row["order"] else []
        assert legal(trace,witness),row
    else:
        assert row["order"]==""
(out/"decisions.csv").write_text(done.stdout)
for text in ["bad|3:3:E:1","bad|0:1:O:2","bad|"+ ";".join(["0:1:E:1"]*9),"again|\nagain|"]:
    probe=out/"bad.txt"
    probe.write_text(text)
    bad=subprocess.run([binary,str(probe)],text=True,capture_output=True,timeout=10)
    assert bad.returncode!=0 and not bad.stdout and bad.stderr
    probe.unlink()
print(f"{len(rows)} histories independently enumerated; {sum(r['decision']=='accept' for r in rows)} accepted.")
print("All witnesses independently checked; four malformed inputs rejected.")
