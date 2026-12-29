"""Run one backend against the same immutable inputs. No implicit fallback."""
from pathlib import Path
import argparse
import csv
import datetime
import json
import math
import platform
import subprocess
import sys
import tempfile
import numpy as np
from reference import (CASES,DATA,ROOT,load,verify_inputs,assess,sha,
                       CELL_TOL,MASS_TOL,SIGNAL_TOL)

def save(path,records):
    with path.open("x",newline="",encoding="utf-8") as f:
        w=csv.DictWriter(f,fieldnames=list(records[0]),lineterminator="\n")
        w.writeheader()
        w.writerows(records)

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--exe",type=Path,required=True)
    ap.add_argument("--backend",choices=["cuda","hip","opencl","cpu","fortran"],required=True)
    ap.add_argument("--device",type=int,default=0)
    ap.add_argument("--launches",type=int,default=5)
    ap.add_argument("--trials",type=int,default=21)
    ap.add_argument("--flags",required=True,help="compiler and build options")
    ap.add_argument("--host",required=True,help="public CPU, RAM and lab conditions")
    ap.add_argument("--out",type=Path,required=True)
    args=ap.parse_args()
    if args.trials<1 or args.launches<1:
        ap.error("positive counts required")
    verify_inputs()
    args.out.mkdir(parents=True,exist_ok=False)
    src={"cuda":"cuda.cu","hip":"hip.cpp","opencl":"opencl.cpp","cpu":"cpu.cpp",
         "fortran":"fortran.f90"}[args.backend]
    files=["main.cpp",src]+(["gpu_common.hpp"] if args.backend in ("cuda","hip") else [])
    exe=args.exe.resolve(strict=True)
    info=dict(backend=args.backend,device=args.device,host=args.host,os=platform.system(),
              version=platform.version(),architecture=platform.machine(),flags=args.flags,
              python=platform.python_version(),numpy=np.__version__,warmups=3,
              trials=args.trials,launches=args.launches,exe_sha256=sha(exe.read_bytes()),
              started_utc=datetime.datetime.now(datetime.timezone.utc).isoformat(),
              sources={f:sha((ROOT/"src"/f).read_bytes()) for f in files},
              tolerances=dict(cell_max=CELL_TOL,mass_error=MASS_TOL,signal_relative=SIGNAL_TOL))
    timings=[]; checks=[]; names=list(CASES)
    with tempfile.TemporaryDirectory() as tmp:
        for launch in range(1,args.launches+1):
            for order in range(len(names)):
                name=names[(launch-1+order)%len(names)]
                x=load(name)
                path=DATA/(name+".f32")
                out=Path(tmp)/f"{name}-{launch}.out"
                cmd=[str(exe),str(path),*map(str,x.shape),str(args.device),str(args.trials),str(out)]
                r=subprocess.run(cmd,text=True,capture_output=True,timeout=240)
                if r.returncode!=0:
                    raise RuntimeError(f"{name} failed, status {r.returncode}\n{r.stderr}\n{r.stdout}")
                lines=r.stdout.splitlines()
                if len(lines)!=args.trials+3 or lines[2]!="trial,total_ms":
                    raise ValueError("unexpected backend output: "+r.stdout[:600])
                for key,line in zip(("runtime","host_compiler"),lines):
                    value=line.split("=",1)[1]
                    if info.setdefault(key,value)!=value:
                        raise ValueError("configuration changed during the run")
                base=dict(backend=args.backend,case=name,launch=launch,position=order+1)
                for i,item in enumerate(csv.DictReader(lines[2:]),1):
                    ms=float(item["total_ms"])
                    if int(item["trial"])!=i or not math.isfinite(ms) or ms<=0:
                        raise ValueError("bad trial record")
                    timings.append(dict(**base,trial=i,total_ms=ms))
                if path.read_bytes()!=x.tobytes():
                    raise ValueError("input changed during run")
                audit=assess(x,out.read_bytes())
                checks.append(dict(**base,input_sha256=sha(x.tobytes()),**audit))
                if not (audit["arithmetic_pass"] and audit["bit_match"]):
                    (args.out/out.name).write_bytes(out.read_bytes())
                print(args.backend,name,launch,"bit_match",audit["bit_match"],
                      "signal_pass",audit["signal_pass"],flush=True)
    save(args.out/"times.csv",timings)
    save(args.out/"checks.csv",checks)
    (args.out/"environment.json").write_text(json.dumps(info,indent=2)+"\n",encoding="utf8",newline="\n")
    if not all(d["arithmetic_pass"] and d["bit_match"] for d in checks):
        sys.exit("Numerical audit flagged a mismatch. Retained failing outputs for diagnosis.")

if __name__=="__main__":
    main()
