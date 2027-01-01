"""Validate the full solution sets against an independent exhaustive predicate."""
import csv
from itertools import product
from pathlib import Path
import sys


def legal(t, domains, d, p):
    a,b,c = t
    if not all(mask & (1<<slot) for slot,mask in zip(t,domains)):
        return False
    masked_distinct = (int(a!=b)<<0) | (int(a!=c)<<1) | (int(b!=c)<<2)
    masked_order = (int(a<b)<<0) | (int(a<c)<<1) | (int(b<a)<<2) | (int(b<c)<<3) | (int(c<a)<<4) | (int(c<b)<<5)
    return (masked_distinct & d) == d and (masked_order & p) == p


def validate_cases(path):
    with Path(path).open(newline="") as stream:
        for i, fields in enumerate(csv.reader(stream)):
            if len(fields) != 6 or any(not x.isascii() or not x.isdecimal() for x in fields):
                raise ValueError(f"malformed calendar row {i}")
            ident,*domains,d,p = map(int,fields)
            if i != ident or any(x >= 16 for x in domains) or d >= 8 or p >= 64:
                raise ValueError(f"calendar outside fixture contract at row {i}")
            yield ident,domains,d,p


def oracle(path):
    return {i:[t for t in product(range(4),repeat=3) if legal(t,domains,d,p)]
            for i,domains,d,p in validate_cases(path)}


def check(data, want):
    lines = data.splitlines()
    if len(lines) != len(want):
        raise ValueError("case missing or duplicated")
    for (i, feasible), line in zip(want.items(),lines):
        expected = f"{i}," + "|".join(":".join(map(str,t)) for t in feasible)
        if line != expected:
            recv = line.partition(",")[2].split("|")
            should = expected.partition(",")[2].split("|")
            raise ValueError(f"case {i} differs: missing {set(should)-set(recv)}, extra {set(recv)-set(should)}")
    return len(lines)


def main(calendars, *outputs):
    want = oracle(calendars)
    assert [len(want[i]) for i in range(12)] == [64,24,4,0,0,16,16,4,1,0,1,0]
    assert set(want[5]).isdisjoint(want[6])
    assert want[2] == [(0,1,2),(0,1,3),(0,2,3),(1,2,3)]
    counts = []
    for outfile in outputs:
        counts.append(check(Path(outfile).read_text(),want))
    if not counts:
        raise ValueError("supply at least one solver output")
    print(f"{len(outputs)} implementations match {len(want)} exact solution sets.")
    print(f"{sum(not v for v in want.values())} empty sets; {sum(map(len,want.values()))} solution tuples.")
    # A fabricated output that preserves case 5's count but substitutes case 6.
    original = Path(outputs[0]).read_text().splitlines()
    original[5] = "5," + original[6].partition(",")[2]
    try:
        check("\n".join(original),want)
    except ValueError as error:
        assert "case 5 differs" in str(error)
        print("Negative control rejected a same-count, wrong-content result.")
    else:
        raise AssertionError("checker accepted a substituted solution set")


if __name__ == "__main__":
    main(*sys.argv[1:])
