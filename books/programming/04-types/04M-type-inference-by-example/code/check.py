import csv
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parent.parent
with (root / "data" / "cases.tsv").open() as handle:
    cases = list(csv.DictReader(handle, delimiter="\t"))
golden = len(cases)
for i in range(100):
    x, y, f = f"x{i}", f"y{i}", f"f{i}"
    cases.extend([
        dict(id=f"alpha-{i}",program=f"(fn {x} (fn {y} (pair {x} {y})))",
             expected="ok:(t0->(t1->(t0*t1)))"),
        dict(id=f"independent-{i}",program=f"(let {f} (fn {x} {x}) (pair (call {f} {i}) (call {f} false)))",
             expected="ok:(Int*Bool)"),
        dict(id=f"occurs-{i}",program=f"(fn {x} (call {x} (pair true {x})))",
             expected="error:occurs")
    ])
for program in sys.argv[1:]:
    rows = subprocess.check_output([program], input="".join(c["program"]+"\n" for c in cases),
                                   text=True).splitlines()
    assert len(rows) == len(cases)
    for fixture, actual in zip(cases, rows):
        assert actual == fixture["expected"], (program, fixture, actual)
    print(Path(program).name, len(rows), "matched:", golden, "golden and", len(rows)-golden, "generated.")

