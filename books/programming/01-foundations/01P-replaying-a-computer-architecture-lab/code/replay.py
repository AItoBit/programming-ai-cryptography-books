"""Compare selected state and full in-region PC traces under QEMU and the RV64I model."""
import argparse
import csv
from pathlib import Path
import re
import struct
import subprocess

from model import run


def addresses(symbols):
    fields = [line.split() for line in symbols.read_text().splitlines()]
    return tuple(next(int(row[0],16) for row in fields if row[-1]==symbol)
                 for symbol in ("region_begin","region_end"))


def qemu_pcs(log, begin, end):
    traces = re.findall(r"(?m)^Trace .*?\[[0-9a-f]+/([0-9a-f]+)/", log.read_text())
    if not traces:
        raise ValueError("QEMU log format changed or trace missing")
    return [pc for pc in (int(w,16) for w in traces) if begin <= pc < end]


def replay(binary, expected_path, qemu, out):
    expected = list(csv.DictReader(expected_path.open()))
    fields = ("case","sum","prefix","remaining","last","structural_count")
    rows = []
    for ref in expected:
        c = ref["case"]
        elf, symbols = [binary/f"case-{c}.{s}" for s in ("elf","nm")]
        begin,end = addresses(symbols)
        log = out/f"case-{c}.qemu.log"
        machine = subprocess.check_output([str(qemu), "-one-insn-per-tb", "-d", "exec,nochain", "-D", str(log), str(elf)], timeout=10)
        predicted, python_trace = run(elf, begin, end)
        qemu_trace = qemu_pcs(log, begin, end)
        state = struct.unpack("<6Q", machine)
        observer = tuple(int(ref[k]) for k in fields[1:5]) + (0,0)
        if machine != predicted or state != observer:
            raise AssertionError(f"state mismatch in case {c}: {state} != {observer}")
        if python_trace != qemu_trace or len(python_trace) != int(ref["structural_count"]):
            raise AssertionError(f"counter or PC mismatch in case {c}")
        for kind, trace in (("qemu",qemu_trace),("model",python_trace)):
            (out/f"case-{c}.{kind}.pc").write_text("".join(f"{pc:08x}\n" for pc in trace))
        rows.append([c, *state[:4], len(qemu_trace),len(python_trace),len(qemu_trace)-len(python_trace),"match"])
    with (out/"matrix.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["case","sum","prefix","remaining","last","qemu_events","model_steps","event_difference","state_check"])
        writer.writerows(rows)
    print(f"{len(rows)} identical observations and full PC sequences; {sum(row[5] for row in rows)} scoped QEMU events.")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    for k in ("binary", "expected", "qemu", "out"):
        p.add_argument(k,type=Path)
    a = p.parse_args()
    a.out.mkdir(parents=True,exist_ok=True)
    replay(a.binary.resolve(),a.expected.resolve(),a.qemu.resolve(),a.out.resolve())
