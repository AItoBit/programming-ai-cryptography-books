"""Compile matched clients, run fixtures and capture paired data."""
import csv
import os
from pathlib import Path
import re
import shlex
import statistics
import subprocess
from tempfile import TemporaryDirectory
from time import perf_counter_ns

ROOT = Path(__file__).resolve().parent.parent
TOOLS = {k: shlex.split(os.environ[k]) for k in ("TSC","KOTLINC","KOTLIN_RUN","SWIFTC")}
LANG = {"ts":"TypeScript","kt":"Kotlin","swift":"Swift"}
DIAG = {"ts":"TS2345","kt":"argument type mismatch","swift":"cannot convert value"}
BAD = {
    "send-before-connect":"send(ready(), 1)",
    "close-twice":"finish(finish(connect(ready())))",
    "connect-twice":"connect(connect(ready()))",
}
GOOD = ["report(finish(send(send(connect(ready()), 2), 5)))",
        "report(finish(connect(ready())))"]

def source(lang,mode,bad):
    left=(ROOT/"code"/f"{mode}.{lang}").read_text()
    printed={"ts":"console.log","kt":"println","swift":"print"}[lang]
    body="\n".join(f"{printed}({r})" for r in GOOD) if bad is None else bad
    if lang=="kt":
        body="fun main() {\n"+"\n".join("    "+line for line in body.splitlines())+"\n}"
    return left+"\n"+body+"\n"

def build(folder,lang,mode,bad=None):
    folder.mkdir()
    path=folder/("Main.kt" if lang=="kt" else f"main.{lang}")
    contents=source(lang,mode,bad)
    path.write_text(contents)
    if lang=="ts":
        artifact=folder/"main.js"
        cmd=[*TOOLS["TSC"],"--strict","--target","ES2022","--outDir",str(folder),str(path)]
        runner=["node",str(artifact)]
    elif lang=="kt":
        artifact=folder/"main.jar"
        cmd=[*TOOLS["KOTLINC"],str(path),"-d",str(artifact)]
        runner=[*TOOLS["KOTLIN_RUN"],str(artifact),"MainKt"]
    else:
        artifact=folder/"main"
        cmd=[*TOOLS["SWIFTC"],str(path),"-o",str(artifact)]
        runner=[str(artifact)]
    start=perf_counter_ns()
    outcome=subprocess.run(cmd,capture_output=True,text=True,timeout=110)
    elapsed=(perf_counter_ns()-start)/1e6
    return outcome,elapsed,len(contents.encode()),artifact,runner

def save(filename,header,rows):
    with (ROOT/"data"/filename).open("w",newline="") as f:
        out=csv.writer(f)
        out.writerow(header)
        out.writerows(rows)

with TemporaryDirectory(prefix="04p-") as scratch:
    root=Path(scratch)
    good,bad=[],[]
    for lang,label in LANG.items():
        for pair in range(1,6):
            order=("weak","strong") if pair%2 else ("strong","weak")
            for pos,mode in enumerate(order,1):
                result,ms,count,artifact,run=build(root/f"{lang}-{pair}-{mode}",lang,mode)
                assert result.returncode==0,result.stderr
                assert subprocess.check_output(run,text=True,timeout=20).splitlines()==["closed:7","closed:0"]
                good.append((label,pair,pos,mode,f"{ms:.3f}",count,artifact.stat().st_size))
        print(label,"10 successful builds and 20 expected lines",flush=True)
        save("builds.csv",("language","pair","order","mode","compile_ms","source_bytes","artifact_bytes"),good)
        for name,expr in BAD.items():
            for mode in ("weak","strong"):
                folder=root/f"{lang}-{name}-{mode}"
                result,_,_,_,run=build(folder,lang,mode,expr)
                diagnostic=result.stderr+result.stdout
                if mode=="strong":
                    assert result.returncode!=0 and re.search(DIAG[lang],diagnostic,re.I),diagnostic
                    line=next(x.strip() for x in diagnostic.splitlines() if re.search(DIAG[lang],x,re.I))
                    bad.append((label,name,mode,"type error",line.replace(str(folder)+"/","")))
                else:
                    assert result.returncode==0,diagnostic
                    refused=subprocess.run(run,capture_output=True,text=True,timeout=20)
                    assert refused.returncode!=0 and "invalid transition" in refused.stderr+refused.stdout,refused
                    bad.append((label,name,mode,"runtime guard","invalid transition"))
        print(label,"three type errors and three runtime refusals",flush=True)
        save("negative.csv",("language","case","mode","caught_at","diagnostic"),bad)
    for label in LANG.values():
        a=[float(x[4]) for x in good if x[0]==label and x[3]=="weak"]
        b=[float(x[4]) for x in good if x[0]==label and x[3]=="strong"]
        d=[after-before for before,after in zip(a,b)]
        print(f"{label}: paired median {statistics.median(d):.1f} ms; range {min(d):.1f} to {max(d):.1f} ms")

