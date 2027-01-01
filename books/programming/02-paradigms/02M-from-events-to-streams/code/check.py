"""Compare observable streams, exact queue accounting, and process peak RSS."""
import argparse
import json
import os
from pathlib import Path
import random
import subprocess
import tempfile


def write(path, bursts):
    with path.open("w") as f:
        for burst in bursts:
            f.write(f"B {len(burst)}\n")
            f.writelines(f"{kind} {t}\n" for kind,t in burst)


def oracle(path):
    seq = iter(path.read_text().splitlines())
    w, accepted, late, peak, burst_peak = 0,0,0,0,0
    counts = {}
    expected = []
    for line in seq:
        n = int(line.split()[1]); burst_peak = max(n,burst_peak)
        for _ in range(n):
            kind, token = next(seq).split()
            time = int(token)
            if kind == "W":
                assert time >= w
                w = time
                for k in sorted(k for k in counts if k <= w):
                    expected.append(f"F,{k},{counts.pop(k)}")
            else:
                k = (time//10+1)*10
                if k <= w:
                    late += 1
                else:
                    accepted += 1
                    counts[k] = counts.get(k,0)+1
                    peak = max(peak,len(counts))
    expected += [f"F,{k},{counts[k]}" for k in sorted(counts)]
    return expected,(accepted,late,peak,burst_peak)


def run(command, path, out_dir):
    with tempfile.TemporaryFile(dir=out_dir) as stdout, tempfile.TemporaryFile(dir=out_dir) as stderr:
        with subprocess.Popen([*command,str(path)],stdout=stdout,stderr=stderr) as child:
            _, status, usage = os.wait4(child.pid, 0)
            child.returncode = os.waitstatus_to_exitcode(status)
            stdout.seek(0)
            return child.returncode,stdout.read().decode().splitlines(),usage.ru_maxrss


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("scala");ap.add_argument("clojure");ap.add_argument("out",type=Path)
    a=ap.parse_args()
    base = Path(__file__).resolve().parents[1]
    a.out.mkdir(parents=True,exist_ok=True)
    rng = random.Random(20270101)
    write(a.out/"seed.trace", [[("E",max(0,i*5+rng.randrange(-30,40))) for _ in range(i%17)]
                               +[("W",5*i)] for i in range(200)])
    write(a.out/"burst.trace", [[("E",i%1000) for i in range(262144)],[("W",500)],[("E",499),("E",500)]])
    (a.out/"truncated.trace").write_text("B 2\nE 1\n")
    paths = [base/"data/edge.trace",a.out/"seed.trace",a.out/"burst.trace"]
    print("case,runtime,style,rep,accepted,late,active_peak,queue_slots,queue_bytes,process_peak_rss_kib")
    for path in paths:
        expected,(ok,late,peak,n)=oracle(path)
        if path.name == "edge.trace":
            assert expected == ["F,10,3","F,20,2","F,30,1","F,40,1"]
            assert (ok,late,peak,n)==(7,3,2,6)
        for runtime,cp in (("scala",a.scala),("clojure",a.clojure)):
            cmd = ["java","-Xms32m","-Xmx128m","-cp",cp]
            cmd += ["Window"] if runtime=="scala" else ["clojure.main",str(base/"code/window.clj")]
            for rep in range(1,4 if path.name=="burst.trace" else 2):
                for style in (("push","pull") if rep%2 else ("pull","push")):
                    queue = n if style=="push" else 0
                    rc,rows,rss=run([*cmd,style],path,a.out)
                    assert rc==0 and rows==expected+[f"S,{ok},{late},{peak},{queue},{8*queue}"],(runtime,style,path,rows)
                    print(f"{path.stem},{runtime},{style},{rep},{ok},{late},{peak},{queue},{8*queue},{rss}")
                    if path.name=="edge.trace":
                        for bad in (base/"data/regression.trace",a.out/"truncated.trace"):
                            assert run([*cmd,style],bad,a.out)[0]!=0,(runtime,style,bad)
    (a.out/"edge-observed.json").write_text(json.dumps(oracle(paths[0]),indent=2)+"\n")


if __name__=="__main__":
    main()
