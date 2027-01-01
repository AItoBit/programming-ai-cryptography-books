import csv
import itertools
import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ["bytes", "points", "breaks", "digits", "present"]

def expect(s):
    return [len(s.encode()), len(s), sum(c == "\n" for c in s),
            sum(c in "0123456789" for c in s), int(not s)]

def main():
    cases = json.loads((ROOT / "data/fixtures.json").read_text())
    for name, s, expected in cases:
        assert expect(s) == expected, name
    for length in range(3):
        for word in itertools.product("x5é\n", repeat=length):
            s = "".join(word)
            cases.append((f"generated-{len(cases)}", s, expect(s)))
    processes = {
        "Python": ["python3", str(ROOT / "code/atlas.py")],
        "Go": [sys.argv[1]],
        "Ruby": ["ruby", str(ROOT / "code/atlas.rb")],
        "Lua": ["lua5.4", str(ROOT / "code/atlas.lua")],
        "Bash": ["bash", str(ROOT / "code/atlas.sh")],
    }
    with (ROOT / "evidence/processes.csv").open("w", newline="") as fp:
        w = csv.writer(fp)
        w.writerow(["language", "case", "command", "status", "stdout_hex", "stderr_hex"])
        for lang, proc in processes.items():
            for name, s, row in cases:
                for tool, value in zip(TOOLS, row, strict=True):
                    p = subprocess.run([*proc, tool], input=s.encode(), capture_output=True, timeout=3)
                    wanted = (value, b"", b"") if tool == "present" else (0, f"{value}\n".encode(), b"")
                    assert (p.returncode, p.stdout, p.stderr) == wanted, (lang, name, tool, p, wanted)
                    w.writerow([lang, name, tool, p.returncode, p.stdout.hex(), p.stderr.hex()])
            for args in ([], ["missing"], ["bytes", "extra"]):
                p = subprocess.run([*proc, *args], input=b"", capture_output=True, timeout=3)
                assert (p.returncode, p.stdout, p.stderr) == (64, b"", b"usage error\n"), (lang, args, p)
                w.writerow([lang, repr(args), "usage", p.returncode, p.stdout.hex(), p.stderr.hex()])
    print(f"{len(cases) * 25} exact process comparisons and 15 usage refusals")
    print("Mutation witness: bytes and points differ on é; newline trimming changes breaks on a9 LF")

if __name__ == "__main__":
    main()
