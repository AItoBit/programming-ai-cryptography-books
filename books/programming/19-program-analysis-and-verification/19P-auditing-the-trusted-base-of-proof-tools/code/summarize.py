import csv
from pathlib import Path
from statistics import median
from sys import argv

root = Path(argv[1])
rows = list(csv.DictReader((root / "timings.csv").open()))
protocol = {("lean", "elaboration"), ("rocq", "elaboration"), ("rocq", "object-recheck")}
modules = ["Fold", "Compile", "Store"]
expected_closed = {"Fold": 3, "Compile": 4, "Store": 3}
expected = {(engine, phase, module, str(i))
            for engine, phase in protocol for module in modules for i in range(1, 8)}
keys = [(r["engine"], r["phase"], r["module"], r["replicate"]) for r in rows]
assert len(keys) == len(expected) and set(keys) == expected
assert all(int(r["elapsed_ns"]) > 0 for r in rows)

with (root / "summary.csv").open("w") as output:
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow(["engine", "phase", "module", "n", "min_ms", "median_ms", "max_ms"])
    for engine, phase in sorted(protocol):
        for module in modules:
            times = [int(r["elapsed_ns"]) / 1e6 for r in rows if
                     (r["engine"], r["phase"], r["module"]) == (engine, phase, module)]
            writer.writerow([engine, phase, module, len(times),
                             round(min(times), 3), round(median(times), 3), round(max(times), 3)])
for module in modules:
    text = (root / f"lean-{module}.log").read_text()
    audits = [line for line in text.splitlines()
              if "does not depend on any axioms" in line or "depends on axioms:" in line]
    assert len(audits) == expected_closed[module], (module, text)
    for line in audits:
        if "depends on axioms:" in line:
            axioms = line.split("depends on axioms:", 1)[1].strip().strip("[]")
            assert set(axioms.split(", ")) <= {"propext", "Quot.sound", "Classical.choice"}, line
    text = (root / f"rocq-{module}.log").read_text()
    assert text.count("Closed under the global context") == expected_closed[module], (module, text)
print("Axiom and assumption inventories verified for ten declarations per proof system.")
print((root / "summary.csv").read_text(), end="")
