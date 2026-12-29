"""Build and run the supplemental OpenCL study. Fail on the first unsuccessful stage."""
import argparse
import hashlib
import os
from pathlib import Path
import platform
import re
import shlex
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

sys.dont_write_bytecode = True
from review import review, require

HERE = Path(__file__).resolve().parent


def save(path, text):
    path.write_text(text, encoding="utf8", newline="\n")


def execute(work, run, name, args):
    with (run/(name+".log")).open("x",encoding="utf8",newline="\n") as log:
        try:
            p=subprocess.run(args,cwd=work,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,
                             text=True,errors="replace",timeout=180)
        except subprocess.TimeoutExpired as e:
            log.write((e.stdout or b"").decode("utf8","replace")+"\nTIMEOUT\n")
            raise
        except OSError as e:
            log.write(str(e)+"\n")
            raise
        out=p.stdout
        if name=="compiler":
            out="\n".join(line for line in out.splitlines()
                          if not line.startswith(("InstalledDir:", "Configuration file:")))+"\n"
        log.write(out)
        if name in ("compile","dlltool"):
            log.write(f"exit status {p.returncode}\n")
    require(p.returncode==0,f"{name} failed. Inspect {log.name}")
    print("PASS",name,flush=True)
    return out


def writer_model():
    """Enumerate both local tile layouts and all local read coordinates."""
    lines=[]
    for width in (2,16):
        writers={}
        for y in range(width):
            for x in range(width):
                address=y*width+x
                require(address not in writers,"two local writers")
                writers[address]=(y,x)
        for y in range(width):
            for x in range(width):
                for p in range(width):
                    require(writers[y*width+p]==(y,p) and writers[p*width+x]==(p,x),
                            "unexpected local producer")
        lines.append(f"PASS host model width {width}: {width*width} unique slots per tile, "
                     f"{2*width**3} local reads per phase from valid slots")
    return lines


def run_validation(args,work,run):
    shutil.copyfile(HERE/"matmul.cpp",work/"matmul.cpp")
    windows=os.name=="nt"
    compiler=args.compiler or ("clang++" if windows else "c++")
    exe="matmul.exe" if windows else "matmul"
    build=[compiler,"-O3","-std=c++17","-Wall","-Wextra","-Werror"]
    if args.headers:
        shutil.copytree(args.headers/"CL",work/"headers/CL")
        build.append("-Iheaders")
    build+=["matmul.cpp","libOpenCL.a" if windows else "-lOpenCL","-o",exe]
    execute(work,run,"compiler",[compiler,"--version"])
    commands=[]
    if windows:
        names=sorted(set(re.findall(r"\bcl[A-Z]\w+(?=\()", (work/"matmul.cpp").read_text())))
        save(work/"OpenCL.def","LIBRARY OpenCL.dll\nEXPORTS\n"+"\n".join(names)+"\n")
        dll=["llvm-dlltool","-m","i386:x86-64","-d","OpenCL.def","-l","libOpenCL.a"]
        commands.append(shlex.join(dll))
        execute(work,run,"dlltool",dll)
    commands.append(shlex.join(build))
    save(run/"build-command.txt","\n".join(commands)+"\n")
    execute(work,run,"compile",build)
    command=[str(work/exe)]
    index=str(args.device)
    execute(work,run,"environment",command+["info",index])
    save(run/"host.txt",f"{platform.system()} {platform.version()} {platform.machine()}\n"
         f"Python {platform.python_version()}\nDevice ordinal {index}\n{args.conditions}\n"
         f"Executable SHA256 {hashlib.sha256((work/exe).read_bytes()).hexdigest()}\n")
    execute(work,run,"correctness",command+["check",index])
    diag=execute(work,run,"diagnostics",command+["audit",index])
    for label in ("BOUNDS","BARRIERS","WRITERS"):
        lines=[]
        for line in diag.splitlines():
            if line.startswith("PASS "):
                shape=line
            if line.startswith("  "+label+" passed"):
                lines.append(shape+" | "+line.strip())
        require(len(lines)==12,"missing "+label+" record")
        if label=="WRITERS":
            lines+=writer_model()
        save(run/(label.lower()+".log"),"\n".join(lines)+"\n")
    if args.check_only:
        return
    execute(work,run,"benchmark",command+["time",index])
    shutil.copyfile(work/"events.csv",run/"events.csv")
    summarize=[sys.executable,str(HERE.parent/"timing.py"),str(run/"benchmark.log")]
    execute(work,run,"summary",summarize)
    files=[HERE/"matmul.cpp",HERE/"review.py",HERE/"validate_opencl.py",HERE.parent/"timing.py"]
    files+=sorted(run.iterdir())
    save(run/"SHA256SUMS","".join(f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.name}\n"
                                  for path in files))
    print(review(run),end="")


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("output",type=Path,help="fresh output directory")
    p.add_argument("--headers",type=Path,help="Khronos OpenCL-Headers root, containing CL/")
    p.add_argument("--device",type=int,default=0,help="GPU ordinal, default 0")
    p.add_argument("--compiler")
    p.add_argument("--conditions",default="Host and scheduling conditions unspecified.")
    p.add_argument("--check-only",action="store_true")
    args=p.parse_args()
    run=args.output.resolve()
    run.mkdir(parents=True,exist_ok=False)
    with TemporaryDirectory(dir=run.parent) as tmp:
        run_validation(args,Path(tmp),run)
