"""Run the real MLIR canonicalizer and challenge an independent checker."""

import csv
from pathlib import Path
import re
from statistics import median
import subprocess
import sys

root = Path(__file__).resolve().parent.parent
out = root / "evidence/replay"
out.mkdir(parents=True, exist_ok=True)
mlir = sys.argv[1]
checker = str(Path(sys.argv[2]).resolve())


def execute(*command, **kwargs):
    return subprocess.run(command, text=True, check=True, **kwargs)


def create(row):
    constant = "" if row["operands"] == "arg-arg" else (
        f'    %lit = arith.constant {row["literal"]} : i8\n'
    )
    left, right = {
        "arg-arg": ("%x", "%x"),
        "arg-constant": ("%x", "%lit"),
        "constant-arg": ("%lit", "%x"),
    }[row["operands"]]
    return (
        "module {\n  func.func @kernel(%x: i8) -> i8 {\n"
        + constant
        + f'    %v = arith.{row["opcode"]} {left}, {right} : i8\n'
        + "    return %v : i8\n  }\n}\n"
    )


def returned_expression(snapshot):
    """Follow the return operand through the one-block experiment."""
    source = snapshot.read_text()
    operations = {}
    for line in source.splitlines():
        match = re.fullmatch(r"\s*(%[a-zA-Z0-9_-]+) = (arith\.\w+) (.*?) : i8", line)
        if match:
            result, operation, operands = match.groups()
            assert result not in operations
            operations[result] = (operation, operands)
    returns = re.findall(r"^\s*return (%[a-zA-Z0-9_-]+) : i8$", source, re.MULTILINE)
    assert len(returns) == 1
    match_arg = re.search(r"func.func @kernel\((%[a-zA-Z0-9_-]+): i8\) -> i8", source)
    assert match_arg
    argument = match_arg.group(1)

    def expression(value, seen):
        if value == argument:
            return ("argument",)
        assert value not in seen
        operation, operands = operations[value]
        if operation == "arith.constant":
            return ("constant", int(operands))
        return (operation, *(expression(part.strip(), seen | {value}) for part in operands.split(",")))

    return expression(returns[0], set())


def main():
    truth = []
    pairs = {}
    entries = []
    with (root / "data/corpus.csv").open() as stream:
        cases = list(csv.DictReader(stream))
    for row in cases:
        name = row["name"]
        src = out / f"{name}-source.mlir"
        before = out / f"{name}-before.mlir"
        after = out / f"{name}-after.mlir"
        src.write_text(create(row))
        execute(mlir, str(src), "-o", str(before))
        execute(mlir, "--canonicalize", str(before), "-o", str(after))
        observed = returned_expression(before) != returned_expression(after)
        proposal = row["proposal"]
        accepted = False
        if proposal:
            execute(checker, proposal, str(before), str(after))
            accepted = True
            entries.append(f"{proposal} {before.name} {after.name}\n")
        assert not accepted or observed, name
        truth.append((name, int(observed), int(accepted), proposal))
        pairs[name] = before, after

    with (out / "coverage.csv").open("w") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["case", "changed_return_expression", "certified", "rule"])
        writer.writerows(truth)

    def reject(rule, before, after):
        attempt = subprocess.run([checker, rule, str(before), str(after)], capture_output=True)
        assert attempt.returncode == 2, (rule, before, after, attempt.returncode)

    add, optimized = pairs["add_zero"]
    mutations = (
        ("wrong-rule", "mul-right-one", add, optimized),
        ("left-zero", "add-right-zero", pairs["zero_add"][0], optimized),
        ("different-op", "add-right-zero", pairs["self_sub"][0], optimized),
        ("wrong-constant", "add-right-zero", pairs["add_two"][0], optimized),
        ("wrong-target", "add-right-zero", add, pairs["mul_zero"][1]),
        ("missing-target", "add-right-zero", add, out / "missing.mlir"),
    )
    for _, rule, before, after in mutations:
        reject(rule, before, after)
    forged = out / "forged-target.mlir"
    forged.write_text(optimized.read_text().replace("return %arg0", "return %ghost"))
    reject("add-right-zero", add, forged)
    # A direct constant return is well-formed but different from this rewrite target.
    execute(mlir, str(pairs["mul_zero"][1]), "-o", "/dev/null")

    batch = out / "certificates.txt"
    batch.write_text("".join(entries))
    assert len(entries) == 2
    with (out / "timings.csv").open("w") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["replicate", "records_per_batch", "elapsed_ns"])
        samples = []
        for i in range(21):
            result = execute(checker, "--batch", batch.name, cwd=out, capture_output=True)
            elapsed = int(result.stdout.strip())
            assert elapsed > 0
            if i:
                writer.writerow([i, len(entries), elapsed])
                samples.append(elapsed)

    changed = sum(change for _, change, _, _ in truth)
    certified = sum(yes for _, _, yes, _ in truth)
    assert changed > certified > 0 and certified == 2
    print(f"Observed {changed} changed return expressions in {len(truth)} cases.")
    print(f"Certified {certified} of {changed}; rejected {len(mutations) + 1} altered requests.")
    print(f"Batch of {len(entries)}, n={len(samples)}, min/median/max ns "
          f"{min(samples)}/{median(samples)}/{max(samples)}")


if __name__ == "__main__":
    main()
