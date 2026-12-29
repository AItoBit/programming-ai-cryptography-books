"""Independent scalar oracle and executable solutions for 12M."""
import argparse
import json
from pathlib import Path
import random
import subprocess

DATA = Path(__file__).resolve().parents[1] / "data"
FIXTURES = json.loads((DATA / "fixtures.json").read_text(encoding="utf-8"))
SCHEDULES = ("baseline", "tiled", "fused")


def reference(a, b, bias):
    """Evaluate row by column with unbounded Python integer arithmetic."""
    m, ka = len(a), len(a[0])
    kb, n = len(b), len(b[0])
    if any(len(row) != ka for row in a) or any(len(row) != n for row in b):
        raise ValueError("ragged matrix")
    if ka != kb or len(bias) != n:
        raise ValueError("incompatible shapes")
    result = [[0] * n for _ in range(m)]
    for i in range(m):
        for j in range(n):
            total = 0
            for p in range(ka):
                total += a[i][p] * b[p][j]
            result[i][j] = total + bias[j]
    return result


def record(a, b, bias):
    shape = [len(a), len(a[0]), len(b), len(b[0]), len(bias)]
    fields = shape + [x for row in a for x in row] + [x for row in b for x in row] + list(bias)
    return " ".join(str(value) for value in fields) + "\n"


def cpu_runs(executable, cases):
    payload = "".join(record(a, b, bias) for a, b, bias in cases)
    proc = subprocess.run([executable], input=payload, text=True, capture_output=True,
                          check=True, timeout=15)
    lines = proc.stdout.splitlines()
    if len(lines) != len(cases) * len(SCHEDULES):
        raise AssertionError(f"unexpected run output: {proc.stdout!r}")
    results = []
    for index, (a, b, _) in enumerate(cases):
        n = len(b[0])
        outputs = {}
        for j, name in enumerate(SCHEDULES):
            row = list(map(int, lines[index * len(SCHEDULES) + j].split()))
            if len(row) != len(a) * n:
                raise AssertionError(f"{name} wrote {len(row)} values")
            outputs[name] = [row[i : i + n] for i in range(0, len(row), n)]
        results.append(outputs)
    return results


def exercise1_two_runtime_inputs(executable):
    cases = [(f["a"], f["b"], f["bias"]) for f in FIXTURES.values()]
    outputs = cpu_runs(executable, cases)
    for name, fixture, args, actual in zip(FIXTURES, FIXTURES.values(), cases, outputs):
        expected = reference(*args)
        assert expected == fixture["expected"]
        assert all(result == expected for result in actual.values()), (name, actual, expected)
        print(f"{name}: {expected} (all three schedules, same process)")
    delta = [right - left for left, right in zip(outputs[0]["fused"][0],
                                                 outputs[1]["fused"][0])]
    assert delta == FIXTURES["original"]["b"][2]
    assert outputs[0]["fused"][1] == outputs[1]["fused"][1]


def exercise2_shape_guard(executable):
    for bad_record, message in (
        ("2 3 2 4 4\n", "incompatible inner dimensions"),
        ("2 3 3 4 3\n", "bias length differs"),
        ("129 1 1 1 1\n", "extent outside"),
        ("1 1 1 1 1 1000001 0 0\n", "out-of-range entry"),
    ):
        proc = subprocess.run([executable], input=bad_record, capture_output=True,
                              text=True, timeout=15)
        assert proc.returncode == 2 and not proc.stdout and message in proc.stderr, proc
        print(proc.stderr.strip())


def exercise3_tile_tails(executable):
    # Fixed pseudo-random inputs, covering square, rectangular and partial tiles.
    rng = random.Random(12)
    shapes = [(m, k, n) for m in (1, 2, 5) for k in (1, 3, 6) for n in (1, 4, 7)]
    cases = [
        ([[rng.randint(-9, 9) for _ in range(k)] for _ in range(m)],
         [[rng.randint(-9, 9) for _ in range(n)] for _ in range(k)],
         [rng.randint(-9, 9) for _ in range(n)])
        for m, k, n in shapes
    ]
    cases.append(([[1_000_000] * 128], [[1_000_000] for _ in range(128)], [1_000_000]))
    for args, actual in zip(cases, cpu_runs(executable, cases)):
        expected = reference(*args)
        assert all(result == expected for result in actual.values()), (actual, expected)
    print(f"tail and range cases: {len(cases)} inputs, {len(cases)*len(SCHEDULES)} exact comparisons")


def exercise4_bias_epilogue(executable, ir_path):
    a = [[1, 2, 3]]
    b = [[-1, 2], [0, -2], [1, 0]]
    deltas = [7, -5]
    bare, shifted = cpu_runs(executable, [(a, b, [0, 0]), (a, b, deltas)])
    for name in SCHEDULES:
        assert bare[name] == reference(a, b, [0, 0])
        assert shifted[name] == reference(a, b, deltas)
        assert [y - x for x, y in zip(bare[name][0], shifted[name][0])] == deltas
    source = ir_path.read_text(encoding="utf-8")
    tiled = source.split("func.func @tiled(", 1)[1].split("func.func @fused(", 1)[0]
    fused = source.split("func.func @fused(", 1)[1]
    assert tiled.count("memref.alloc") == tiled.count("memref.dealloc") == 1
    assert "memref.alloc" not in fused and "memref.dealloc" not in fused
    print("bias applied once per column; tiled temporary present, fused temporary absent in MLIR")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path)
    parser.add_argument("input_mlir", type=Path)
    args = parser.parse_args()
    executable = args.executable.resolve()
    exercise1_two_runtime_inputs(executable)
    exercise2_shape_guard(executable)
    exercise3_tile_tails(executable)
    exercise4_bias_epilogue(executable, args.input_mlir)
