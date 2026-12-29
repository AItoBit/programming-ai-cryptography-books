"""Launch the serial and MPI solvers, collecting paired numerical checks and rank times."""
import argparse
import csv
import hashlib
import math
from pathlib import Path
import subprocess
import sys

def launch(cmd):
    p = subprocess.run(list(map(str,cmd)), text=True, capture_output=True, timeout=180)
    if p.returncode:
        raise RuntimeError(f"Failed {cmd}\n{p.stdout}\n{p.stderr}")
    if p.stderr.strip():
        print(p.stderr.rstrip(),file=sys.stderr)
    return list(csv.reader(p.stdout.splitlines(),skipinitialspace=True))

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serial",type=Path,required=True)
    parser.add_argument("--parallel",type=Path,required=True)
    parser.add_argument("--launcher",default="mpiexec")
    parser.add_argument("--localonly",action="store_true",help="Intel MPI on Windows only")
    parser.add_argument("--out",type=Path,required=True,help="new output directory")
    args = parser.parse_args()
    if sys.byteorder != 'little':
        raise RuntimeError("The archived files assume a little-endian host.")
    directory = args.out
    directory.mkdir(parents=True,exist_ok=False)
    clock=[]; fields=[]
    for n in (4,20,32,64,128,256):
        # N=4 and 20 test one-row ownership and odd-step buffer selection.
        repeats = 9 if n==128 else 1
        baseline = directory/f"n{n}.bin"
        for p in ((0,3) if n in (4,20) else ((0,1,2,4) if n==128 else (0,4))):
            prefix = [args.launcher]+(["-localonly"] if args.localonly else [])
            exe = prefix+["-n",p,args.parallel.resolve()] if p else [args.serial.resolve()]
            path = directory/f"n{n}-p{p}.bin" if p else baseline
            rows = launch(exe+[n,repeats,path.resolve()])
            raw = path.read_bytes()
            if len(raw)!=8*(n+1)**2 or baseline.read_bytes()!=raw:
                raise ValueError(f"Grid size or bitwise match failed at N={n} P={p}")
            fields.append((n,p,hashlib.sha256(raw).hexdigest()))
            if p:
                path.unlink()  # Only the just-created, verified duplicate.
            if len(rows)!=repeats*max(1,p):
                raise ValueError("Wrong number of timing records")
            for index,row in enumerate(rows):
                trial,rank = divmod(index,max(1,p))
                if not p:
                    row.insert(1,"0")
                if (int(row[0]),int(row[1]))!=(trial+1,rank) or len(row)!=5:
                    raise ValueError("Wrong trial or rank")
                calc,comm,total = map(float,row[2:])
                if not (all(math.isfinite(v) and v>=0 for v in (calc,comm,total))
                        and math.isclose(calc+comm,total,abs_tol=1e-8)):
                    raise ValueError("Clock consistency failed")
                if n==128:
                    if total<=0: raise ValueError("Clock resolution too low")
                    clock.append((n,p,trial+1,rank,calc,comm,total))
            print(f"PASS N={n} {'P='+str(p) if p else 'serial'}",flush=True)
    for file,cols,rows in [
            ("rank_times.csv","n,p,trial,rank,compute_ms,exchange_ms,total_ms",clock),
            ("fields.csv","n,p,sha256",fields)]:
        with (directory/file).open("x",encoding="ascii",newline="") as stream:
            writer=csv.writer(stream,lineterminator="\n")
            writer.writerow(cols.split(","))
            writer.writerows(rows)

if __name__=="__main__":
    main()
