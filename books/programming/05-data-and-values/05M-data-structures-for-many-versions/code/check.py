import csv
from pathlib import Path
import random
import shlex
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
trace = ROOT/"data"/"operations.txt"

def generate():
    rng=random.Random(50133)
    operations=["undo","get 0","set -1 0"]
    operations.extend(f"append {i*i-4}" for i in range(65))
    operations.extend(["set 0 99","get 0","set 63 -18","get 63","undo",
                       "get 63","undo","get 0","undo","append -99","get 63","set 64 19"])
    for _ in range(110):
        k=rng.randrange(4)
        i=rng.randrange(-1,66)
        if k==0: operations.append(f"append {rng.randrange(-80,80)}")
        if k==1: operations.append(f"set {i} {rng.randrange(-80,80)}")
        if k==2: operations.append("undo")
        if k==3: operations.append(f"get {i}")
    return operations

def encode(snapshot):
    return ";".join(map(str,snapshot))

def golden(operations):
    current=[()]
    archive=[()]
    for i,op in enumerate(operations,1):
        action,*arguments=op.split()
        idx=int(arguments[0]) if arguments else None
        old=current[-1]
        status,copied,new="ok",0,0
        if action=="undo":
            if len(current)>1:current.pop()
            else:status="empty-history"
        elif action=="get":
            status=f"value:{old[idx]}" if 0<=idx<len(old) else "bounds"
        elif action=="append" and len(old)==64:
            status="capacity"
        elif action=="set" and not 0<=idx<len(old):
            status="bounds"
        else:
            if action=="append":
                slot=len(old)
                new_state=old+(idx,)
            else:
                slot=idx
                new_state=old[:slot]+(int(arguments[1]),)+old[slot+1:]
            # Each old node exists iff some earlier position lies in its interval.
            copied=sum((slot//span)*span < len(old) for span in (64,16,4,1))
            new=4-copied
            current.append(new_state)
            archive.append(new_state)
        yield ",".join(map(str,(i,status,copied,new,encode(current[-1]),"|".join(map(encode,archive)))))

if sys.argv[1:] == ["--generate"]:
    trace.write_text("\n".join(generate())+"\n")
else:
    operations=trace.read_text().splitlines()
    expected=list(golden(operations))
    for command in sys.argv[1:]:
        proc=subprocess.run(shlex.split(command)+[str(trace)],text=True,capture_output=True,check=True)
        actual=proc.stdout.splitlines()
        assert len(actual)==len(expected),(command,proc.stderr)
        for e,a in zip(expected,actual):
            assert e==a,(command,e[:150],a[:150])
        print(shlex.split(command)[-1],len(expected),"steps matched including every archived snapshot")
    with (ROOT/"data"/"costs.csv").open("w",newline="") as f:
        w=csv.writer(f)
        w.writerow(("step","operation","result","copied","new"))
        for op,line in zip(operations,expected):
            at,result,copied,new,*_=line.split(",")
            w.writerow((at,op,result,copied,new))
    print("Totals (including boundary failures and undo):",
          tuple(sum(int(row.split(",")[i]) for row in expected) for i in (2,3)))
    print("Archived snapshot appearances:",sum(len(row.split(",")[-1].split("|")) for row in expected))

