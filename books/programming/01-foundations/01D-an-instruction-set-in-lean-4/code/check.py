"""Inspect trace equality, invariants, and independently predicted exercise rows."""
import collections
from pathlib import Path
import sys


def read(path):
    observed = {}
    for line in Path(path).read_text().splitlines():
        ident, index, status, pc, r0, r1, r2, r3, halt, event = line.split(",")
        regs = tuple(map(int, (r0,r1,r2,r3)))
        assert all(0 <= x < 65536 for x in regs)
        observed.setdefault(ident, []).append((int(index), status, int(pc), regs, int(halt), event))
    return observed


def check(observed):
    for ident, rows in observed.items():
        assert rows[0] == (0, "start", 0, (0,0,0,0), 0, "-"), ident
        assert all(row[1] == "step" for row in rows[1:-1]), ident
        assert rows[-1][1] in {"halt", "fetch", "opcode", "fuel"}, ident
        completed = rows[1:] if rows[-1][1] == "halt" else rows[1:-1]
        assert [row[0] for row in completed] == list(range(1,len(completed)+1)), ident
        if rows[-1][1] != "halt":
            assert (rows[-1][0], *rows[-1][2:5]) == (rows[-2][0], *rows[-2][2:5]), ident
        assert rows[-1][4] == int(rows[-1][1] == "halt"), ident
    assert observed["halt"][-1] == (1,"halt",1,(0,0,0,0),1,"-")
    assert observed["carry"][-1] == (3,"halt",3,(0,0,0,0),1,"-")
    assert observed["same-register"][2] == (2,"step",2,(17,0,0,0),0,"17=17")
    assert observed["same-register"][3][3] == (17,0,0,0)
    assert observed["stored-result"][3] == (3,"step",3,(42,17,0,0),0,"17=42")
    assert observed["branch-zero"][-1][:3] == (2,"halt",2)
    assert observed["branch-taken"][-1][:3] == (3,"halt",4)
    assert observed["branch-forever"][-1][:3] == (16,"fuel",1)
    assert observed["invalid-target"][-1][:3] == (2,"fetch",1023)
    assert observed["sum-from-01u"][-1] == (29,"halt",9,(14,37,0,5),1,"-")
    assert all(rows[-1][:3] == (0,"opcode",0)
               for ident, rows in observed.items() if ident.startswith("reject-"))
    statuses = collections.Counter(rows[-1][1] for rows in observed.values())
    print(f"{len(observed)} cases, {sum(map(len, observed.values()))} rows; final statuses {dict(sorted(statuses.items()))}.")


if __name__ == "__main__":
    left, right = map(Path, sys.argv[1:])
    assert left.read_bytes() == right.read_bytes(), "whole traces differ"
    check(read(left))
