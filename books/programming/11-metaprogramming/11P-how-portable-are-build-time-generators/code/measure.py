"""Measure clean and edited warm macro builds without assuming cache reuse."""
import csv
import os
from pathlib import Path
import subprocess
import statistics
import sys
import time

code, data, evidence = map(lambda x:Path(x).resolve(),sys.argv[1:4])
temp=Path(sys.argv[4]).resolve()
commands={
    "nim": lambda suffix,dir:["nim","c","--verbosity:0","--hints:off",
                             "--nimcache:"+str(dir/"cache"),"--out:codec","serial."+suffix],
    "cr": lambda suffix,dir:["crystal","build","--no-color","-o","codec","serial."+suffix],
    "d": lambda suffix,dir:["ldc2","-of=codec","serial."+suffix],
}
def source(suffix,spec,tag):
    return (code/f"serializer.{suffix}.in").read_text().replace("SCHEMA_TOKEN",spec).replace("BUILD_TOKEN",str(tag))
def compiler(suffix,directory,spec,tag):
    (directory/f"serial.{suffix}").write_text(source(suffix,spec,tag))
    env=dict(os.environ, XDG_CACHE_HOME=str(directory/"xdg"),CRYSTAL_CACHE_DIR=str(directory/"crystal"))
    start=time.monotonic_ns()
    proc=subprocess.run(commands[suffix](suffix,directory),cwd=directory,env=env,
                        capture_output=True,text=True,timeout=90)
    elapsed=time.monotonic_ns()-start
    return proc,elapsed
def expected(layout,tag):
    rows=[f"build={tag}"]
    for n in (0,1,255,256,65535):
        for s in ("","A","Hello,:","zz"):
            raw=s.encode("ascii")
            left=n.to_bytes(2,"big")
            right=bytes([len(raw)])+raw
            encoded=left+right if layout=="id_first" else right+left
            rows.append(f"{n},{len(raw)},{encoded.hex()}")
    return rows
with (data/"layouts.csv").open() as fp:
    layouts=list(csv.DictReader(fp))
times=[]
for layout in layouts:
    key=layout["layout"]
    for rep in range(3):
        # Rotate tool order to spread a simple order effect.
        stack=list(commands)
        stack=stack[rep:]+stack[:rep]
        for suffix in stack:
            folder=temp/f"{key}-{rep}-{suffix}"
            folder.mkdir()
            for tag,kind in enumerate(("clean","edit")):
                build,elapsed=compiler(suffix,folder,layout["schema"],tag)
                assert build.returncode==0, build.stdout+build.stderr
                result=subprocess.run([str(folder/"codec")],cwd=folder,check=True,
                                      capture_output=True,text=True,timeout=10)
                assert result.stdout.splitlines()==expected(key,tag),(suffix,key,kind,result.stdout)
                times.append((suffix,key,rep,kind,elapsed))
                if rep==0:
                    (data/f"{suffix}-{key}-{kind}.txt").write_text(result.stdout)
                    if kind=="edit":
                        (data/f"{suffix}-{key}.{suffix}").write_text(source(suffix,layout["schema"],tag))
for suffix in commands:
    for index, malformed in enumerate(("id:u32,label:text","id:u16,id:u16")):
        folder=temp/f"invalid-{index}-{suffix}"
        folder.mkdir()
        proc,_=compiler(suffix,folder,malformed,0)
        assert proc.returncode and "unsupported schema" in proc.stdout+proc.stderr,(suffix,proc)
        (evidence/f"diagnostic-{suffix}-{index}.log").write_text(proc.stdout+proc.stderr)
with (data/"builds.csv").open("w",newline="") as fp:
    writer=csv.writer(fp,lineterminator="\n")
    writer.writerow(["compiler","layout","repetition","build","elapsed_ns"])
    writer.writerows(times)
assert len(times)==36
with (data/"summary.csv").open("w",newline="") as fp:
    writer=csv.writer(fp,lineterminator="\n")
    writer.writerow(["compiler","layout","build","runs","min_ns","median_ns","max_ns"])
    for tool in commands:
        for layout in layouts:
            key=layout["layout"]
            for kind in ("clean","edit"):
                values=[ns for t,k,rep,mode,ns in times if (t,k,mode)==(tool,key,kind)]
                assert len(values)==3
                writer.writerow([tool,key,kind,len(values),min(values),statistics.median(values),max(values)])
print((data/"summary.csv").read_text(),end="")
print("36 timed builds, 720 wire records checked, and 6 generated compiler diagnoses captured.")
