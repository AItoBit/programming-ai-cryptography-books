"""Compile one toolchain, check all results against an integer oracle, and time it."""
import argparse
import csv
import json
import os
from pathlib import Path
import platform
import re
import shlex
import subprocess
import tempfile

METHODS = ["direct", "pipeline", "callback", "fresh", "reuse"]
SOURCE = {"rust": "query.rs", "cpp": "query.cpp", "swift": "query.swift"}
FLAGS = {
    "rust": ["--edition=2021", "-C", "opt-level=3", "-D", "warnings"],
    "cpp": ["-std=c++20", "-O3", "-Wall", "-Wextra", "-Werror"],
    "swift": ["-O", "-warnings-as-errors"],
}
ROOT = Path(__file__).resolve().parent


def run(command):
    return subprocess.check_output(command, text=True)


def reference(n, threshold, seed):
    period = 2**32
    total = kept = 0
    for _ in range(n):
        seed = (1664525 * seed + 1013904223) % period
        value = (seed // 4096) % 4096
        if value < threshold:
            total += value + value + value + 1
            kept += 1
    return total, kept


def excerpt(language, command, binary, source, directory):
    if language == "swift":
        emitted = directory / "query.sil"
        run([*command, "-emit-sil", str(source), "-o", str(emitted)])
        pattern = r"^// (?:direct|pipeline|callback|gather|sumBuffer)\("
        chunks = [part for part in emitted.read_text().split("\n\n")
                  if re.match(pattern, part)]
    else:
        assembly = run(["objdump", "-d", "-C", str(binary)])
        pattern = r"^[0-9a-f]+ <[^>]*(?:::(?:direct|pipeline|callback|gather|sum_buffer)|(?:direct|pipeline|callback|gather|sum_buffer)\()"
        chunks = [part for part in assembly.split("\n\n") if re.match(pattern, part)]
    assert chunks, "expected generated functions in code inspection"
    result = []
    for chunk in chunks:
        lines = chunk.splitlines()
        # Keep all call sites even when the body is larger than the excerpt.
        chosen = set(range(min(32, len(lines))))
        chosen.update(i for i, line in enumerate(lines)
                      if re.search(r"\bcall[q]?\b|\bapply\b|alloc_ref", line))
        keep = [line for i, line in enumerate(lines) if i in chosen]
        result.append("\n".join(keep) + f"\n[excerpt: {len(keep)}/{len(lines)} lines]")
    return "\n\n".join(result) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("language", choices=SOURCE)
    parser.add_argument("compiler")
    parser.add_argument("output", type=Path)
    parser.add_argument("label")
    options = parser.parse_args()
    compiler = shlex.split(options.compiler)
    source = ROOT / SOURCE[options.language]
    assert reference(0, 2048, 42) == (0, 0)
    assert reference(5, 0, 42) == (0, 0)
    assert reference(5, 4096, 42) == (37937, 5)
    options.output.mkdir(parents=True, exist_ok=True)
    stem = f"{options.language}-{options.label}"
    command = [*compiler, *FLAGS[options.language]]
    hardware = next(line.split(":", 1)[1].strip()
                    for line in Path("/proc/cpuinfo").read_text().splitlines()
                    if line.startswith("model name"))
    metadata = {
        "version": run([*compiler, "--version"]).strip(),
        "build": shlex.join([*command, source.name, "-o", "query"]),
        "hardware": hardware, "platform": platform.platform(),
        "image_version": os.environ.get("ImageVersion", "local workspace"),
        "affinity": sorted(os.sched_getaffinity(0)),
        "python": platform.python_version(),
    }
    with tempfile.TemporaryDirectory() as temp:
        work = Path(temp)
        binary = work / "query"
        run([*command, str(source), "-o", str(binary)])
        (options.output / f"{stem}.inspect.txt").write_text(
            excerpt(options.language, command, binary, source, work))
        negative = subprocess.run([binary, "direct", "9", "4097", "42", "1"], capture_output=True)
        assert negative.returncode == 2 and not negative.stdout
        for size, threshold, seed in ((0, 2048, 42), (5, 0, 42), (5, 4096, 42), (17, 2048, 113)):
            expected, _ = reference(size, threshold, seed)
            for method in METHODS:
                fields = run([str(binary), method, str(size), str(threshold), str(seed), "1"]).strip().split(",")
                assert len(fields) == 3 and int(fields[2]) == expected
        rows = []
        for size in (4096, 1048576):
            for threshold in (256, 3072):
                expected, kept = reference(size, threshold, 42)
                for block in range(10):
                    start = block % len(METHODS)
                    order = METHODS[start:] + METHODS[:start]
                    if block >= len(METHODS):
                        order = list(reversed(order))
                    for slot, method in enumerate(order):
                        index, nanos, actual = map(int, run(
                            [str(binary), method, str(size), str(threshold), "42", "1"]).strip().split(","))
                        assert index == 0 and nanos > 0 and actual == expected
                        rows.append((size, threshold, 42, kept, block, slot, method, nanos, actual))
        with (options.output / f"{stem}.csv").open("w", newline="") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(("size", "threshold", "seed", "kept", "block", "slot", "method", "ns", "checksum"))
            writer.writerows(rows)
    metadata.update(negative_cases=1, edge_assertions=20, measurements=len(rows))
    (options.output / f"{stem}.json").write_text(json.dumps(metadata, indent=2) + "\n")
    print(stem, metadata["version"].splitlines()[0], f"{len(rows)} checked timings, 20 edge cases and one rejection")


if __name__ == "__main__":
    main()
