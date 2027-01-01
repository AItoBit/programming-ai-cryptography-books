import csv
import sys
from pathlib import Path

plans = dict((fields[0],fields[1:]) for fields in
             (line.split() for line in Path("data/workflows.txt").read_text().splitlines()))
with open(sys.argv[1]) as reader:
    rows = list(csv.DictReader(reader))
assert len(rows) == 18
seen = set()
legacy = ["notify","payment","stock"]
for row in rows:
    name, k, policy = row["workflow"], int(row["boundary"]), row["policy"]
    assert (name,k,policy) not in seen and policy in {"manual","compiled"}
    seen.add((name,k,policy))
    assert 0 <= k <= len(plans[name])
    prefix = plans[name][:k]
    order = row["undo"].split("+") if row["undo"] else []
    expect = list(reversed(prefix)) if policy == "compiled" else [x for x in legacy if x in prefix]
    assert order == expect
    remainder = sorted(set(prefix).difference(order))
    assert row["residual"] == "+".join(remainder)
    assert bool(remainder) == (name == "extended" and policy == "manual" and k >= 3)
print("Eighteen Scala cases matched the independent oracle; two expected legacy failures.")
