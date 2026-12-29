"""Run the CUDA evidence chain, recording the first failure in a fresh directory."""
from pathlib import Path
import argparse
import hashlib
import json
import platform
import subprocess
import sys

CODE = Path(__file__).resolve().parent
STAGES = ["compiler", "hardware", "sanitizer-version", "compile", "correctness",
          "memcheck", "synccheck", "racecheck", "benchmark", "summary", "replay"]

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def validate(directory, architecture, nvcc="nvcc", sanitizer="compute-sanitizer", smi="nvidia-smi"):
    directory = Path(directory)
    directory.mkdir(parents=True)
    binary = directory / ("tiled.exe" if sys.platform=="win32" else "tiled")
    build=[nvcc,"-std=c++17","-O2","-lineinfo","-arch="+architecture,
           str(CODE/"tiled.cu"),"-o",str(binary)]
    # Save only an actual build invocation as build-command.txt.
    data={"os":platform.system(), "target_requested":architecture,
          "inputs":{name:digest(CODE/name) for name in
                    ("tiled.cu","tile.cuh","timing.py","validate_gpu.py")},
          "stages":{k:"not run" for k in STAGES}}
    try:
        rev=subprocess.run(["git","rev-parse","HEAD"],cwd=CODE,check=True,
                           capture_output=True,text=True).stdout.strip()
    except (OSError,subprocess.CalledProcessError):
        rev="unavailable in export"
    data["checkout"]=rev
    (directory/"revision.txt").write_text(rev+"\n",encoding="utf8")

    def record():
        (directory/"status.json").write_text(json.dumps(data,indent=2)+"\n",encoding="utf8")

    def stage(key,cmd):
        print("Checking",key,flush=True)
        path=directory/(key+".log")
        with path.open("w",encoding="utf8") as log:
            try:
                subprocess.run(cmd,check=True,stdout=log,stderr=subprocess.STDOUT)
            except (OSError,subprocess.CalledProcessError) as ex:
                reason=("exit "+str(ex.returncode) if isinstance(ex,subprocess.CalledProcessError)
                        else (cmd[0]+" unavailable: "+str(ex.strerror)))
                print(reason,file=log)
                data["stages"][key]="failed"
                data["first_failure"]=key
                record()
                raise RuntimeError(key+" failed; see "+str(path)) from ex
        data["stages"][key]="passed"
        record()

    record()
    stage("compiler",[nvcc,"--version"])
    stage("hardware",[smi,"--query-gpu=name,driver_version,compute_cap","--format=csv"])
    stage("sanitizer-version",[sanitizer,"--version"])
    (directory/"build-command.txt").write_text("\n".join(build)+"\n",encoding="utf8")
    stage("compile",build)
    stage("correctness",[str(binary)])
    for tool in ("memcheck","synccheck","racecheck"):
        stage(tool,[sanitizer,"--tool",tool,"--error-exitcode","3",str(binary)])
    stage("benchmark",[str(binary),"--benchmark"])
    cmd=[sys.executable,str(CODE/"timing.py"),str(directory/"benchmark.log")]
    stage("summary",cmd)
    stage("replay",cmd)
    if (directory/"summary.log").read_bytes()!=(directory/"replay.log").read_bytes():
        data["stages"]["replay"]="mismatch"
        data["first_failure"]="replay"
        record()
        raise RuntimeError("summaries differ")

if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("directory",type=Path)
    ap.add_argument("--arch",required=True,help="actual CUDA target, for example sm_80")
    ap.add_argument("--nvcc",default="nvcc")
    ap.add_argument("--sanitizer",default="compute-sanitizer")
    ap.add_argument("--smi",default="nvidia-smi")
    a=ap.parse_args()
    try:
        validate(a.directory,a.arch,a.nvcc,a.sanitizer,a.smi)
    except (RuntimeError,OSError) as e:
        ap.exit(1,f"Stopped: {e}\n")
    print("CUDA sequence complete. Review every diagnostic log before interpreting times.")
