import csv
import hashlib
import json
import os
from pathlib import Path
import platform
import shlex
import shutil
import statistics
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TOOLS = {"gcc": "gcc-13", "llvm": "clang-18"}
VERSIONS = {"gcc": "13.3.0", "llvm": "18.1.3"}
COMMON = ["-std=c17", "-O3", "-march=x86-64-v2", "-mtune=generic",
          "-ffp-contract=off", "-fno-lto", "-Wall", "-Wextra", "-Werror"]
VECTOR = {"gcc": ["-fopt-info-vec-all"], "llvm": ["-Rpass=loop-vectorize",
          "-Rpass-missed=loop-vectorize", "-Rpass-analysis=loop-vectorize"]}
SCALAR = {"gcc": ["-fno-tree-loop-vectorize", "-fno-tree-slp-vectorize"],
          "llvm": ["-fno-vectorize", "-fno-slp-vectorize"]}
W = (1 << 32) - 1
MASK64 = (1 << 64) - 1


def call(args):
    result = subprocess.run([str(v) for v in args], text=True, capture_output=True)
    if result.returncode:
        raise RuntimeError(f"{shlex.join(map(str, args))}:\n{result.stderr}")
    return result


def oracle(kernel, n):
    source = [(2654435761 * i + 7) & W for i in range(n)]
    acc = result = 0
    for i, x in enumerate(source):
        if kernel == "affine":
            y = (5 * x + 9) & W
        elif kernel == "prefix":
            acc = (acc + x) & W
            y = acc
        else:
            y = source[(31337 * i + 19) % n]
        result = (result * 65599 + y) & MASK64
    return result


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def versions():
    for family, tool in TOOLS.items():
        key = "-dumpfullversion" if family == "gcc" else "-dumpversion"
        found = call([tool, key]).stdout.strip()
        if found != VERSIONS[family]:
            raise RuntimeError(f"{tool} expected {VERSIONS[family]}, found {found}")


def parse_pair(rows, suite, tool, variant):
    durations = [int(row["total_ns"]) / int(row["reps"])
                 for row in rows if row["case"] == suite and row["compiler"] == tool
                 and row["variant"] == variant]
    assert len(durations) == 9 and min(durations) > 0
    return durations


def summarize(rows, suites, summary):
    with summary.open("w", newline="") as out:
        writer = csv.writer(out)
        writer.writerow(["case", "gcc_vector_median_ns", "llvm_vector_median_ns",
                         "paired_gcc_over_llvm_median", "paired_min", "paired_max",
                         "paired_gcc_scalar_over_vector", "paired_llvm_scalar_over_vector"])
        for case in suites:
            a, b = [parse_pair(rows, case, compiler, "vector") for compiler in TOOLS]
            c, d = [parse_pair(rows, case, compiler, "scalar") for compiler in TOOLS]
            ratios = [i / j for i, j in zip(a, b, strict=True)]
            row = [case, statistics.median(a), statistics.median(b),
                   statistics.median(ratios), min(ratios), max(ratios),
                   statistics.median(i / j for i, j in zip(c, a, strict=True)),
                   statistics.median(i / j for i, j in zip(d, b, strict=True))]
            writer.writerow(row)
            print(f"{case}: median GCC/LLVM = {row[3]:.3f}, paired range {row[4]:.3f}–{row[5]:.3f}")


def experiment(evidence):
    versions()
    cpus = sorted(os.sched_getaffinity(0))
    os.sched_setaffinity(0, {cpus[0]})
    print(f"{platform.platform()} · inherited single-core affinity: {cpus[0]}")
    info = Path("/proc/cpuinfo").read_text()
    model = next(s.split(":", 1)[1].strip() for s in info.splitlines() if s.startswith("model name"))
    print(f"CPU model: {model}; {platform.python_implementation()} {platform.python_version()}")
    tools = {family: {"banner": call([tool, "--version"]).stdout.splitlines()[0],
                      "sha256": sha(Path(shutil.which(tool)).resolve())}
             for family, tool in TOOLS.items()}
    for value in tools.values():
        print(value["banner"])
    scope = ["code/kernels.c", "code/kernels.h", "code/runner.c",
             "code/experiment.py", "data/cases.csv"]
    geometry = {"platform": platform.platform(), "cpu": model, "affinity": [cpus[0]],
                "tools": tools, "sources": {path: sha(ROOT / path) for path in scope}}
    (evidence / "manifest.json").write_text(json.dumps(geometry, indent=2) + "\n")
    cases = list(csv.DictReader((ROOT / "data/cases.csv").open()))
    rows, commands = [], []
    with tempfile.TemporaryDirectory() as tmp:
        build = Path(tmp)
        binaries = {}
        def build_with(args):
            commands.append(shlex.join(map(str, args)))
            return call(args)
        driver = build / "runner.o"
        build_with([TOOLS["gcc"], *COMMON, "-c", ROOT / "code/runner.c", "-o", driver])
        for compiler, tool in TOOLS.items():
            for variant in ("vector", "scalar"):
                key = (compiler, variant)
                name = "-".join(key)
                flags = VECTOR[compiler] if variant == "vector" else SCALAR[compiler]
                source = ROOT / "code/kernels.c"
                asm, obj, exe = evidence / f"{name}.s", build / f"{name}.o", build / name
                result = build_with([tool, *COMMON, *flags, "-S", source, "-o", asm])
                (evidence / f"{name}.remarks.txt").write_text(result.stderr)
                build_with([tool, "-march=x86-64-v2", "-c", asm, "-o", obj])
                build_with([TOOLS["gcc"], "-fno-lto", driver, obj, "-o", exe])
                binaries[key] = exe
        for exe in binaries.values():
            completed = subprocess.run([exe, "gather", "0", "1"], capture_output=True)
            assert completed.returncode == 2
            for kernel in ("affine", "prefix", "gather"):
                _, digest = map(int, call([exe, kernel, 1, 1]).stdout.strip().split(","))
                assert digest == oracle(kernel, 1)
        for entry in cases:
            kernel, n, reps = entry["kernel"], int(entry["words"]), int(entry["reps"])
            label = f"{kernel}-{n}"
            expected = oracle(kernel, n)
            keys = list(binaries)
            for pair in range(9):
                shift = pair % len(keys)
                order = keys[shift:] + keys[:shift]
                if pair % 2:
                    order.reverse()
                for i, key in enumerate(order):
                    delta, digest = map(int, call([binaries[key], kernel, n, reps]).stdout.strip().split(","))
                    assert delta > 0 and digest == expected
                    rows.append(dict(case=label, kernel=kernel, words=n, reps=reps,
                                     pair=pair, position=i, compiler=key[0], variant=key[1],
                                     total_ns=delta, digest=digest))
    (evidence / "build-commands.txt").write_text("\n".join(commands) + "\n")
    with (evidence / "samples.csv").open("w", newline="") as out:
        w = csv.DictWriter(out, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    assert len(rows) == 324
    summarize(rows, list(dict.fromkeys(x["case"] for x in rows)), evidence / "summary.csv")
    print("324 timed executions with exact full-output checks and Python digests")
    print("12 single-element runs; 4 empty-input refusals; 4 archived assemblies")


if __name__ == "__main__":
    experiment(ROOT / "evidence")
