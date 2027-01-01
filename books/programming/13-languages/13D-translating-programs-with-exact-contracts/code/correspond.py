import csv
import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]


def model(expression, x):
    def checked(n):
        if not -1000000 <= n <= 1000000:
            raise ValueError(n)
        return n
    checked(x)
    tokens = iter(expression.split())
    def next_expr():
        tag = next(tokens)
        if tag == "x":
            return x
        if tag in ("add", "sub", "mul"):
            a, b = next_expr(), next_expr()
            return checked({"add": a + b, "sub": a - b, "mul": a * b}[tag])
        return checked(int(tag))
    ans = next_expr()
    if next(tokens, None) is not None:
        raise ValueError("tokens left over")
    return ans


def invoke(args):
    p = subprocess.run(args, text=True, capture_output=True, timeout=15)
    return p.returncode, p.stdout, p.stderr


def expected(expr, x):
    try:
        return (0, str(model(expr, x)) + "\n", "")
    except ValueError:
        return (65, "", "contract error\n")


def main():
    tmp = Path(sys.argv[1])
    source = tmp / "source"
    target = tmp / "target"
    syntax, mismatch, rows = 0, False, []
    evidence = ROOT / "evidence"
    (evidence / "generated").mkdir(exist_ok=True)
    for i, (expr, inputs) in enumerate(json.loads((ROOT / "data/expressions.json").read_text())):
        status, rust, stderr = invoke([source, "emit", expr])
        assert not status and not stderr
        path = evidence / "generated" / f"case_{i}.rs"
        path.write_text(rust)
        artifact = tmp / "generated"
        subprocess.run(["rustc", "--edition=2024", path, "-o", artifact], check=True, timeout=15)
        for x in inputs:
            want = expected(expr, x)
            for name, cmd in [("OCaml", [source, "eval", expr, str(x)]),
                              ("Rust VM", [target, expr, str(x)]),
                              ("Rust output", [artifact, str(x)])]:
                got = invoke(cmd)
                assert got == want, (expr, x, name, got, want)
                rows.append([i, expr, x, name, *got])
        if expr == "sub 9 x":
            swapped = rust.replace("((9i64) - (x))", "((x) - (9i64))")
            assert swapped != rust
            mutation = tmp / "mutation.rs"
            mutation.write_text(swapped)
            bad = tmp / "bad"
            subprocess.run(["rustc", "--edition=2024", mutation, "-o", bad], check=True)
            assert expected(expr, 6)[1] == "3\n" and invoke([bad, "6"])[1] == "-3\n"
            mismatch = True
    for expr in ("", "add x", "sub 2 3 x", "div x 2", "add +1 x", "add 0x10 x",
                 "1000001", "x\t"):
        for cmd in ([source, "eval", expr, "1"], [source, "emit", expr], [target, expr, "1"]):
            assert invoke(cmd) == (65, "", "contract error\n"), cmd
            syntax += 1
    assert mismatch
    with (evidence / "comparisons.csv").open("w", newline="") as fp:
        w = csv.writer(fp)
        w.writerow(["case", "expression", "x", "implementation", "status", "stdout", "stderr"])
        w.writerows(rows)
    print(f"{len(rows)} bounded evaluation observations; {syntax} syntax refusals")
    print("Swapping code-generation operand order changed the witness from 3 to -3")


if __name__ == "__main__":
    main()
