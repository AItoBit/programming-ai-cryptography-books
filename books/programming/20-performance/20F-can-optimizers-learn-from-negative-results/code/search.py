"""Measure a finite schedule space before replaying three order policies."""
import csv
from pathlib import Path
from statistics import median
import time

import numpy as np
import tvm
from tvm.script import tirx as T

root = Path(__file__).resolve().parent.parent
out = root / "evidence"
schedules = {"scalar": 1, "v2": 2, "v4": 4, "v8": 8, "v16": 16, "bad": 1}
traces = ("case", "split", "operator", "size", "schedule", "status", "compile_ns",
          "tune_median_ns", "confirm_median_ns")
budget = 3
snippet = {
    "add": "A[k] + B[k]",
    "mul": "A[k] * B[k]",
    "affine": "A[k] * T.float32(2) + B[k]",
    "absdiff": "T.abs(A[k] - B[k])",
}


def source(n, op, schedule):
    width = schedules[schedule]
    expr = "A[k]" if schedule == "bad" else snippet[op]
    head = [
        "@T.prim_func",
        "def main(a: T.handle, b: T.handle, c: T.handle):",
        '    T.func_attr({"global_symbol": "main", "tirx.noalias": True})',
        f'    A = T.match_buffer(a, ({n},), "float32")',
        f'    B = T.match_buffer(b, ({n},), "float32")',
        f'    C = T.match_buffer(c, ({n},), "float32")',
    ]
    if width == 1:
        body = [f"    for k in range({n}):", f"        C[k] = {expr}"]
    else:
        blocks, last = divmod(n, width)
        body = [f"    for i in range({blocks}):", f"        for j in T.vectorized({width}):",
                f"            C[i * {width} + j] = {expr.replace('[k]', f'[i * {width} + j]')}",
                f"    for j in range({last}):",
                f"        C[{blocks * width} + j] = {expr.replace('[k]', f'[{blocks * width} + j]')}"]
    return "\n".join(head + body) + "\n"


def sample(exe, args, expected, rounds, calls):
    times = []
    for _ in range(rounds):
        start = time.perf_counter_ns()
        for _ in range(calls):
            exe(*args)
        end = time.perf_counter_ns()
        assert np.array_equal(args[2].numpy(), expected)
        assert end > start
        times.append((end - start) / calls)
    return times


def collect(tasks, stream):
    results = {}
    raw = []
    for task in tasks:
        name, split, op = (task[k] for k in ("case", "split", "op"))
        n = int(task["size"])
        a = (np.arange(n, dtype=np.float32) % 13) - 6
        b = (np.arange(n, dtype=np.float32) % 7) + 1
        expected = {
            "add": lambda: a + b, "mul": lambda: a * b,
            "affine": lambda: 2 * a + b, "absdiff": lambda: np.abs(a - b),
        }[op]()
        ta, tb = (tvm.runtime.tensor(x, device=tvm.cpu(0)) for x in (a, b))
        results[name] = {}
        for schedule in schedules:
            code = source(n, op, schedule)
            (out / "tir" / f"{name}-{schedule}.py").write_text(code)
            begin = time.perf_counter_ns()
            module = tvm.script.from_source(code, extra_vars={"T": T})
            executable = tvm.compile(tvm.IRModule({"main": module}), target="llvm", tir_pipeline="tirx")
            compile_ns = time.perf_counter_ns() - begin
            output = tvm.runtime.tensor(np.full(n, np.nan, dtype=np.float32), device=tvm.cpu(0))
            args = ta, tb, output
            executable(*args)
            if not np.array_equal(output.numpy(), expected):
                if schedule != "bad":
                    observed = output.numpy()
                    wrong = np.flatnonzero(observed != expected)
                    print(code, flush=True)
                    raise AssertionError((name, schedule, len(wrong), wrong[:10],
                                          observed[wrong[:10]], expected[wrong[:10]]))
                results[name][schedule] = ("incorrect", None, None)
                raw.append((name, split, op, n, schedule, "incorrect", compile_ns, "", ""))
                continue
            assert schedule != "bad"
            tune = sample(executable, args, expected, 5, 30)
            confirm = sample(executable, args, expected, 9, 50)
            for phase, series in (("tune", tune), ("confirm", confirm)):
                for i, elapsed in enumerate(series, 1):
                    print(name, schedule, phase, i, elapsed, sep=",", file=stream)
            results[name][schedule] = ("valid", median(tune), median(confirm))
            raw.append((name, split, op, n, schedule, "valid", compile_ns,
                        median(tune), median(confirm)))
    with (out / "outcomes.csv").open("w") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(traces)
        writer.writerows(raw)
    return results


def rank(tasks, results):
    wins = dict.fromkeys(schedules, 0)
    losses = dict.fromkeys(schedules, 0)
    for task in tasks:
        if task["split"] != "train":
            continue
        trial = results[task["case"]]
        best = min(x[1] for x in trial.values() if x[0] == "valid")
        winner = min((name for name in schedules if trial[name][0] == "valid"),
                     key=lambda name: trial[name][1])
        wins[winner] += 1
        for name, (status, elapsed, _) in trial.items():
            if status != "valid" or elapsed > 1.2 * best:
                losses[name] += 1
    return {"fixed": list(schedules),
            "winners": sorted(schedules, key=lambda name: -wins[name]),
            "failures": sorted(schedules, key=lambda name: (losses[name], -wins[name]))}


def evaluate(tasks, results, priorities):
    with (out / "replay.csv").open("w") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(("case", "policy", "full_order", "full_reference", "first_near_rank",
                         "budget", "selected", "confirmation_ratio"))
        for task in tasks:
            if task["split"] == "train":
                continue
            name = task["case"]
            trial = results[name]
            baseline = min(x[2] for x in trial.values() if x[0] == "valid")
            optimal = min((k for k in schedules if trial[k][0] == "valid"), key=lambda k: trial[k][2])
            for policy, order in priorities.items():
                assert len(order) == len(schedules) and set(order) == set(schedules)
                observed = [s for s in order[:budget] if trial[s][0] == "valid"]
                choice = min(observed, key=lambda s: trial[s][1]) if observed else None
                near = next(i for i, s in enumerate(order, 1)
                            if trial[s][0] == "valid" and trial[s][2] <= 1.05 * baseline)
                writer.writerow((name, policy, "|".join(order), optimal, near, budget, choice or "",
                                 "" if choice is None else trial[choice][2] / baseline))


def main():
    assert tvm.runtime.enabled("llvm")
    (out / "tir").mkdir(parents=True, exist_ok=True)
    with (root / "data/workloads.csv").open() as input_file:
        tasks = list(csv.DictReader(input_file))
    with (out / "samples.csv").open("w") as stream:
        print("case,schedule,phase,repetition,ns_per_call", file=stream)
        results = collect(tasks, stream)
    priorities = rank(tasks, results)
    evaluate(tasks, results, priorities)
    # A hard blacklist would remove a future winner in this controlled example.
    synthetic_training_failures = {"scalar"}
    synthetic_holdout = {"scalar": 5, "v2": 8}
    assert min(synthetic_holdout, key=synthetic_holdout.get) in synthetic_training_failures
    print("TVM", tvm.__version__, "NumPy", np.__version__, "LLVM CPU backend.")
    print(f"Compiled {len(tasks) * len(schedules)} candidates; {len(tasks)} deliberate mutants rejected.")
    print((out / "replay.csv").read_text())


if __name__ == "__main__":
    main()
