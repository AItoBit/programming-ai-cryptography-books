import json
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parent.parent

def case(commands, name, blob, expected):
    rejected = expected.startswith("ERR")
    for command in commands:
        run = subprocess.run(command, input=blob, capture_output=True, check=False)
        output = (expected + "\n").encode()
        if rejected:
            assert (run.returncode, run.stdout, run.stderr) == (2, b"", output), (name, command)
        else:
            assert (run.returncode, run.stdout, run.stderr) == (0, output, b""), (name, command)

def main():
    commands = [[sys.argv[1]], ["node", sys.argv[2]]]
    fixed = json.loads((root / "data/cases.json").read_text())
    for name, plain, expected in fixed:
        case(commands, name, plain.encode(), expected)
    for name, raw, expected in [
        ("truncated", b"LABEL=\xe2\x82", "ERR encoding"),
        ("unpaired", b"#\xed\xa0\x80", "ERR encoding"),
        ("overlong", b"PORT=\xc0\xaf", "ERR encoding"),
        ("exact-limit", b"#" + b"x" * 4095, "port=8080 workers=4 label_present=false"),
        ("over-limit", b"#" + b"x" * 4096, "ERR too-large"),
        ("size-before-encoding", b"\xff" * 4097, "ERR too-large"),
    ]:
        case(commands, name, raw, expected)
    for workers in range(0, 37):
        if 1 <= workers <= 32:
            expected = f"port=8080 workers={workers} label_present=false"
        else:
            expected = "ERR workers"
        case(commands, f"workers-{workers}", f"WORKERS={workers}\n".encode(), expected)
    for index in range(32):
        name = f"PrivateValue_{index}"
        case(commands, "unknown key privacy", f"{name}=other_secret\n".encode(), "ERR unknown-key")
        case(commands, "malformed line privacy", f"secret-{name}".encode(), "ERR bad-line")
    print(f"Both implementations passed {len(fixed) + 6 + 37 + 64} shared cases.")
if __name__ == "__main__":
    main()
