import csv
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
evidence = ROOT / "evidence"


def main():
    result = subprocess.run([sys.argv[1], evidence / "histories.csv"], check=True,
                            text=True, capture_output=True, timeout=15)
    print(result.stdout, end="")
    states = {group[0]: int(group[1]) for group in
              re.findall(r"budget=3 force=(false|true) states=(\d+)", result.stdout)}
    specs = json.loads((ROOT / "data/cases.json").read_text())
    with tempfile.TemporaryDirectory() as location, (evidence / "checker.csv").open("w", newline="") as file:
        folder = Path(location)
        shutil.copyfile(ROOT / "code/Workflow.tla", folder / "Workflow.tla")
        w = csv.writer(file)
        w.writerow(["case","force_last_ack","fairness","property","tlc_exit","matched_states"])
        for name, force, spec, prop, should_pass in specs:
            setting = str(force).lower()
            config = (f"SPECIFICATION {spec}\nCONSTANTS\n  Budget = 3\n  ForceLast = {setting.upper()}\n"
                      f"INVARIANT Safety\nPROPERTY {prop}\n")
            (folder / "Workflow.cfg").write_text(config)
            shutil.copyfile(folder / "Workflow.cfg", evidence / f"{name}.cfg")
            proc = subprocess.run(["java","-XX:+UseParallelGC","-cp",os.environ["TLA_JAR"],"tlc2.TLC",
                                   "-workers","1","-deadlock","-metadir",str(folder / (name + "-states")),
                                   "-config","Workflow.cfg","Workflow"],
                                  cwd=folder, text=True, capture_output=True, timeout=90)
            log = proc.stdout + proc.stderr
            (evidence / f"{name}.log").write_text(log)
            n = ""
            if should_pass:
                assert proc.returncode == 0 and "No error has been found" in log, log
                counts = re.findall(r"([0-9,]+) distinct states found", log)
                assert counts, log
                n = int(counts[-1].replace(",",""))
                assert n == states[setting], (n, states, log)
            else:
                assert proc.returncode != 0 and ("Temporal properties were violated" in log or
                        re.search(r"Temporal property .*violated", log)), log
            w.writerow([name,force,spec,prop,proc.returncode,n])
            print("TLC", name, "confirmed" if should_pass else "expected liveness counterexample", n)
    print("Go and TLC agreed on both bounded reachable-state counts")


if __name__ == "__main__":
    main()
