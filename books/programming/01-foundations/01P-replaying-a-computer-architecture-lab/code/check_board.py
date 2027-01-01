"""Compare board state without treating real cycles as simulator steps."""
import argparse
import csv
from pathlib import Path
import struct


def read(binary):
    raw = binary.read_bytes()
    if len(raw) != 48:
        raise ValueError(f"incomplete binary record: {binary}")
    return struct.unpack("<6Q", raw)


def check(expected, directory):
    with expected.open() as stream:
        for ref in csv.DictReader(stream):
            ident = ref["case"]
            observed = read(directory/f"case-{ident}.bin")
            want = tuple(int(ref[field]) for field in ("sum","prefix","remaining","last"))
            if observed[:4] != want:
                raise ValueError(f"architectural observation mismatch in case {ident}")
            instrumented = directory/f"case-{ident}.counters.bin"
            if instrumented.exists() and instrumented.stat().st_size:
                measured = read(instrumented)
                if measured[:4] != want:
                    raise ValueError(f"instrumented state mismatch in case {ident}")
                instret, cycles = measured[4:]
                print(f"case {ident}: state matches; instret delta={instret}, cycle delta={cycles}")
            else:
                print(f"case {ident}: state matches; board counters pending")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("expected", type=Path)
    parser.add_argument("board", type=Path)
    args = parser.parse_args()
    check(args.expected,args.board)
