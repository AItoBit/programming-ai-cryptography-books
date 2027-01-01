import os
from pathlib import Path
import random
import shlex
import subprocess
import sys
from tempfile import TemporaryDirectory

root=Path(__file__).resolve().parent.parent
names=["A","B","A.child","B.child"]
fixtures=["call A 1","call A.child 2","peek A","peek B","shadow A.child -3",
          "call B.child 7","peek B","shadow B 1","peek A.child","peek B.child"]
rng=random.Random(6109)
for i in range(270):
    cmd=rng.choice(["call","peek","shadow"])
    who=rng.choice(names)
    fixtures.append(f"{cmd} {who}"+("" if cmd=="peek" else f" {rng.randint(-40,40)}"))

def expect():
    counts={"A":0,"B":100}
    yield "step,action,closure,defined_in,count_owner,bonus_owner,result,A,B"
    for i,line in enumerate(fixtures,1):
        cmd,who,*tail=line.split()
        owner=who[0]
        counts[owner]+=int(tail[0]) if tail else 0
        nested=len(who)>1
        bonus=(10 if owner=="A" else 20) if nested else 0
        yield ",".join(map(str,(i,cmd,who,who,owner,who if nested else "root",
                               counts[owner]+bonus,counts["A"],counts["B"])))

if sys.argv[1:]==["--generate"]:
    (root/"data"/"operations.txt").write_text("\n".join(fixtures)+"\n")
else:
    expected="\n".join(expect())+"\n"
    input=root/"data"/"operations.txt"
    assert input.read_text()=="\n".join(fixtures)+"\n"
    scheme=shlex.split(os.environ.get("SCHEME","chezscheme"))
    commands=[["node",str(root/"code"/"viewer.mjs")],scheme+["--script",str(root/"code"/"viewer.scm")]]
    for cmd in commands:
        trace=subprocess.check_output(cmd+[str(input)],text=True,timeout=25)
        assert trace==expected,cmd
        with TemporaryDirectory() as t:
            path=Path(t)/"bad.txt"
            for bad in ("call ghost 1","call A","peek A 1","shadow B 1111"):
                path.write_text(bad+"\n")
                fail=subprocess.run(cmd+[str(path)],capture_output=True,text=True,timeout=25)
                assert fail.returncode!=0 and "invalid operation" in fail.stderr,(cmd,bad,fail)
        print(Path(cmd[0]).name,len(fixtures),"exact traces matched; four invalid operations rejected")
    (root/"data"/"trace.csv").write_text(trace)

