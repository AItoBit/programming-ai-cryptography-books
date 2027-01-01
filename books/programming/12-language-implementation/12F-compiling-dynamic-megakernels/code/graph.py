import csv
import ctypes
import json
from pathlib import Path
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
MASK = (1 << 32) - 1


def levels(deps):
    n = len(deps)
    if not 1 <= n <= 128:
        raise ValueError("bad task count")
    following = [[] for _ in deps]
    need = []
    for i, pred in enumerate(deps):
        if len(pred) > 4 or len(set(pred)) != len(pred):
            raise ValueError("repeated parent or fan-in too large")
        need.append(len(pred))
        for p in pred:
            if type(p) is not int or p < 0 or p >= n or p == i:
                raise ValueError("invalid parent")
            following[p].append(i)
    group = [i for i, degree in enumerate(need) if degree == 0]
    result = []
    while group:
        result.append(group)
        next_group = []
        for i in group:
            for j in following[i]:
                need[j] -= 1
                if need[j] == 0:
                    next_group.append(j)
        group = sorted(next_group)
    if sum(map(len, result)) != n:
        raise ValueError("cycle")
    return result


def oracle(deps, column):
    cache = {}
    def evaluate(task):
        if task not in cache:
            cache[task] = (17 * task + column + sum(evaluate(p) for p in deps[task])) & MASK
        return cache[task]
    return [evaluate(i) for i in range(len(deps))]


def write_schedule(path, deps, width, batches):
    flat = [t for group in batches for t in group]
    ends, starts = [0], [0]
    for group in batches:
        ends.append(ends[-1] + len(group))
    for pred in deps:
        starts.append(starts[-1] + len(pred))
    parents = [p for pred in deps for p in pred]
    rows = [[len(deps), width, len(batches)], flat, ends, starts, parents]
    path.write_text("".join(" ".join(map(str, row)) + "\n" for row in rows))


def emit_mlir(name, deps, batches):
    lines = [f"  func.func @{name}(%column: i32) -> i32 {{", "    %zero = arith.constant 0 : i32"]
    for group in batches:
        for i in group:
            lines.append(f"    %s{i} = arith.constant {17*i} : i32")
            lines.append(f"    %v{i}_0 = arith.addi %s{i}, %column : i32")
            for j, p in enumerate(deps[i], 1):
                lines.append(f"    %v{i}_{j} = arith.addi %v{i}_{j-1}, %v{p}_{len(deps[p])} : i32")
    for i, parents in enumerate(deps):
        prev = "%zero" if i == 0 else f"%sum{i-1}"
        lines.append(f"    %sum{i} = arith.addi {prev}, %v{i}_{len(parents)} : i32")
    return "\n".join([*lines, f"    return %sum{len(deps)-1} : i32", "  }"])


def run(evidence):
    data = json.loads((ROOT / "data/graphs.json").read_text())
    for bad in ([[1], [0]], [[0]], [[], [2]], [[], [0, 0]], []):
        try:
            levels(bad)
        except ValueError:
            pass
        else:
            raise AssertionError("graph validator accepted an invalid graph")
    assert levels(data[1]["deps"]) == [[1], [2, 3], [0], [4]]
    assert oracle(data[1]["deps"], 0) == [119, 17, 51, 68, 238]
    modules = []
    with (evidence / "scheduling_cpu.csv").open("w", newline="") as out:
        w = csv.writer(out)
        w.writerow(["graph", "tasks", "edges", "levels", "sample", "build_ns"])
        for case in data:
            name, width, deps = case["name"], case["width"], case["deps"]
            if not 1 <= width <= 65535 or not name.isidentifier():
                raise ValueError("invalid fixture")
            batches = levels(deps)
            for i in range(11):
                a = time.perf_counter_ns()
                repeat = levels(deps)
                elapsed = time.perf_counter_ns() - a
                assert repeat == batches
                w.writerow([name, len(deps), sum(map(len, deps)), len(batches), i, elapsed])
            write_schedule(evidence / f"{name}.schedule", deps, width, batches)
            modules.append(emit_mlir(name, deps, batches))
    stage = evidence / "graphs.mlir"
    stage.write_text("module {\n" + "\n".join(modules) + "\n}\n")
    with (evidence / "graphs.llvm.mlir").open("w") as out:
        subprocess.run(["mlir-opt-19", stage, "--convert-arith-to-llvm", "--convert-func-to-llvm"], stdout=out, check=True)
    with (evidence / "graphs.ll").open("w") as out:
        subprocess.run(["mlir-translate-19", "--mlir-to-llvmir", evidence / "graphs.llvm.mlir"], stdout=out, check=True)
    so = Path(sys.argv[1]) / "graphs.so"
    subprocess.run(["clang-18", "-Wno-override-module", "-shared", "-fPIC", evidence / "graphs.ll", "-o", so], check=True)
    lib = ctypes.CDLL(str(so))
    columns = 0
    for case in data:
        func = getattr(lib, case["name"])
        func.argtypes = [ctypes.c_uint32]
        func.restype = ctypes.c_uint32
        for col in range(case["width"]):
            assert func(col) == sum(oracle(case["deps"], col)) & MASK
            columns += 1
    print(f"CPU: {columns} native MLIR/LLVM column checks; 5 invalid graphs rejected")
    print("CPU: 33 measured schedule construction samples; no GPU claims")


if __name__ == "__main__":
    run(ROOT / "evidence")
