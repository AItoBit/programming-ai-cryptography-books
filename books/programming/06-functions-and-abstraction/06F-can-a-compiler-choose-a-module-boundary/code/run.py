"""Infer a two-way module boundary and test it on compiled LLVM code."""
import argparse
from collections import Counter
from copy import deepcopy
import csv
import ctypes
from itertools import combinations
import json
import os
from pathlib import Path
import platform
from statistics import median
import subprocess
import tempfile
from time import perf_counter_ns

from lowering import Build, modules

FIXTURE = Path(__file__).with_name("fixture.json")
MASK = (1 << 64) - 1


def load_fixture(path):
    spec = json.loads(path.read_text())
    names = [node["name"] for node in spec["nodes"]]
    if len(names) != 6 or len(set(names)) != 6:
        raise ValueError("experiment requires six distinct functions")
    seen = set()
    for node in spec["nodes"]:
        if not node["name"].isidentifier() or set(node["callees"]) - seen:
            raise ValueError("callee order must describe an acyclic graph")
        seen.add(node["name"])
    if len(spec["roots"]) != 3 or set(spec["roots"]) - seen:
        raise ValueError("expected three valid driver roots")
    return spec


def edge(a, b):
    return tuple(sorted((a, b)))


def change(spec, changed):
    modified = deepcopy(spec)
    for node in modified["nodes"]:
        if node["name"] in changed:
            node["offset"] += 1
    return modified


def history(spec, directory):
    """Recreate the published synthetic history, then read real commit diffs."""
    def git(*args, env=None):
        return subprocess.check_output(["git", "-C", str(directory), *args], text=True, env=env)

    directory.mkdir()
    git("init", "-q")
    git("config", "user.name", "Fixture Author")
    git("config", "user.email", "fixture@example.invalid")
    git("config", "commit.gpgsign", "false")
    git("config", "core.autocrlf", "false")
    snapshots = []
    all_changes = [[], *spec["training_commits"], *spec["held_out_commits"]]
    for i, changed in enumerate(all_changes):
        if changed:
            spec = change(spec, changed)
        for node in spec["nodes"]:
            (directory / (node["name"] + ".json")).write_text(json.dumps(node, sort_keys=True) + "\n")
        phase = "initial" if not i else "train" if i <= len(spec["training_commits"]) else "held_out"
        stamp = f"2026-01-{i+1:02d}T12:00:00Z"
        git("add", ".")
        git("commit", "-qm", f"{phase} {i}", env={
            **os.environ, "GIT_AUTHOR_DATE": stamp, "GIT_COMMITTER_DATE": stamp,
        })
        snapshots.append(spec)
    commits = git("rev-list", "--reverse", "HEAD").splitlines()
    records = []
    for i, sha in enumerate(commits[1:], 1):
        changed = sorted(Path(p).stem for p in git("diff-tree", "--no-commit-id", "--name-only", "-r",
                                                  sha).splitlines())
        assert changed == sorted(all_changes[i])
        records.append({"phase": "train" if i <= len(spec["training_commits"]) else "held_out",
                        "commit": sha, "changed": changed})
    return snapshots[len(spec["training_commits"])], records


def work_reference(spec, mode, n, seed, calls=None):
    graph = {node["name"]: node for node in spec["nodes"]}

    def evaluate(name, value):
        node = graph[name]
        current = (value * node["factor"] + node["offset"]) & MASK
        for child in node["callees"]:
            if calls is not None:
                calls[name, child] += 1
            current ^= evaluate(child, value)
        return current

    if mode not in (0, 1, 2, 3) or n < 0:
        raise ValueError("invalid workload mode or negative count")
    return sum(evaluate(spec["roots"][i % 3 if mode == 3 else mode], 3*i+seed)
               for i in range(n)) & MASK


def engine(path):
    shared = ctypes.CDLL(str(path))
    shared.work.argtypes = [ctypes.c_uint64] * 3
    shared.work.restype = ctypes.c_uint64
    return shared


def find_trace(spec, clang, work):
    layout = spec["human_first_module"]
    library, _ = Build(clang, work / "trace").update(modules(spec, layout, traced=True))
    shared = engine(library)
    shared.count.argtypes = [ctypes.c_uint64]
    shared.count.restype = ctypes.c_uint64
    counts = Counter()
    for mode, n, seed in spec["training_profiles"]:
        expected = work_reference(spec, mode, n, seed, counts)
        assert shared.work(n, seed, mode) == expected
    names = [node["name"] for node in spec["nodes"]]
    for i, a in enumerate(names):
        for j, b in enumerate(names):
            assert shared.count(i*len(names)+j) == counts[a, b]
    return counts


def candidates(spec, trace, records, include_trace=True):
    names = [node["name"] for node in spec["nodes"]]
    history_pairs = Counter(edge(a, b) for row in records if row["phase"] == "train"
                            for a, b in combinations(row["changed"], 2))
    trace_pairs = Counter()
    for (a, b), frequency in trace.items():
        trace_pairs[edge(a, b)] += frequency
    weights = spec["coefficients"]
    pairs = []
    for a, b in combinations(names, 2):
        p = edge(a, b)
        h, t = history_pairs[p], trace_pairs[p]
        w = weights["history"] * h
        if include_trace:
            w += weights["trace"] * (t // weights["trace_bucket"])
        pairs.append((a, b, h, t, w))
    choices = []
    for suffix in combinations(names[1:], 2):
        group = (names[0], *suffix)
        score = sum(w for a, b, h, t, w in pairs if (a in group) != (b in group))
        choices.append((score, group))
    return sorted(choices), pairs


def checks(spec, clang, work, candidates_data):
    assert len(candidates_data) == 10 and len({pair[1] for pair in candidates_data}) == 10
    assert work_reference(spec, 3, 0, 2) == 0
    try:
        work_reference(spec, 4, 0, 2)
    except ValueError:
        pass
    else:
        raise AssertionError("unsupported driver mode")
    try:
        modules(spec, ("absent", "index", "lookup"))
    except ValueError:
        pass
    else:
        raise AssertionError("missing node accepted")
    malformed = work / "broken.ll"
    malformed.write_text("define i64 @bad() { ret i32 0 }\n")
    rejected = subprocess.run([clang, "-x", "ir", "-c", str(malformed),
                               "-o", str(work / "broken.o")], capture_output=True, text=True)
    assert rejected.returncode and "value doesn't match function result type" in rejected.stderr
    (work / "llvm-negative.txt").write_text(rejected.stderr.replace(str(work), "<temporary>"))


def csv_file(path, field_names, rows):
    with path.open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(field_names)
        writer.writerows(rows)


def experiment(spec, clang, output, work):
    snapshot, records = history(spec, work / "repo")
    trace = find_trace(snapshot, clang, work)
    choices, pair_rows = candidates(spec, trace, records)
    history_only, _ = candidates(spec, trace, records, include_trace=False)
    checks(snapshot, clang, work, choices)
    layouts = {"human": tuple(spec["human_first_module"]),
               "combined": choices[0][1], "history-only": history_only[0][1]}
    assert layouts["human"] != layouts["combined"], "fixture does not discriminate"
    output.mkdir(parents=True, exist_ok=True)
    (output / "history.json").write_text(json.dumps(records, indent=2) + "\n")
    (output / "llvm-negative.txt").write_text((work / "llvm-negative.txt").read_text())
    csv_file(output / "traces.csv", ("caller", "callee", "count"),
             ((a,b,n) for (a,b), n in sorted(trace.items())))
    csv_file(output / "pairs.csv", ("a", "b", "cochanges", "calls_either_way", "weight"), pair_rows)
    csv_file(output / "candidates.csv", ("cut_score", "first_module"),
             ((score, " ".join(group)) for score, group in choices))
    written, runtime = [], []
    updates = [row["changed"] for row in records if row["phase"] == "held_out"]
    count, seed = 393216, 17
    should_equal = work_reference(snapshot, 3, count, seed)
    summaries = {}
    for label, group in layouts.items():
        samples = output / "llvm" / label
        samples.mkdir(parents=True, exist_ok=True)
        sources = modules(snapshot, group)
        for name, source in sources.items():
            (samples / f"{name}.ll").write_text(source)
        summaries[label] = {
            "first_module": group,
            "combined_score": next(s for s,g in choices if set(g) == set(group)),
            "history_score": next(s for s,g in history_only if set(g) == set(group)),
        }
    samples = output / "llvm" / "trace"
    samples.mkdir(parents=True, exist_ok=True)
    for name, source in modules(snapshot, layouts["human"], traced=True).items():
        (samples / f"{name}.ll").write_text(source)
    canonical_layouts = list(layouts)
    for trial in range(9):
        order = canonical_layouts[trial % 3:] + canonical_layouts[:trial % 3]
        for label in order:
            group = layouts[label]
            build = Build(clang, work / f"{trial}-{label}")
            library, prepared = build.update(modules(snapshot, group), "clean.so")
            assert prepared == ["module1", "module2", "driver"]
            executable = engine(library)
            for mode in range(4):
                for size, value in [(0, 0), (1, 3), (29, 2), (55, 144)]:
                    assert executable.work(size, value, mode) == work_reference(snapshot, mode, size, value)
            assert executable.work(count, seed, 3) == should_equal
            start = perf_counter_ns()
            got = executable.work(count, seed, 3)
            duration = perf_counter_ns() - start
            assert got == should_equal
            runtime.append((trial, label, count, seed, duration, got))
            # Record an idle incremental check before exercising historical edits.
            idle, unchanged = build.update(modules(snapshot, group), "clean.so")
            assert idle == library and not unchanged
            modified = snapshot
            for edit, changed in enumerate(updates):
                modified = change(modified, changed)
                start = perf_counter_ns()
                updated, touched = build.update(modules(modified, group), f"edit{edit}.so")
                duration = perf_counter_ns() - start
                membership = set(group)
                expected_rebuilds = int(bool(membership.intersection(changed))) + int(bool(set(changed) - membership))
                assert len(touched) == expected_rebuilds and "driver" not in touched
                expected = work_reference(modified, 3, 22, 11)
                assert engine(updated).work(22, 11, 3) == expected
                written.append((trial, label, edit, " ".join(changed), len(touched), duration, expected))
    csv_file(output / "runtime.csv", ("trial","layout","count","seed","ns","checksum"), runtime)
    csv_file(output / "incremental.csv", ("trial","layout","edit","changes","modules","ns","checksum"), written)
    for label in layouts:
        builds = [row for row in written if row[1] == label]
        summaries[label]["held_out_module_compilations_per_replay"] = sum(row[4] for row in builds)//9
        summaries[label]["incremental_median_ms"] = round(median(row[5] for row in builds)/1e6,3)
        summaries[label]["runtime_median_ms"] = round(median(row[4] for row in runtime if row[1] == label)/1e6,3)
    metadata = {"compiler": subprocess.check_output([clang,"--version"],text=True).strip(),
                "git": subprocess.check_output(["git","--version"],text=True).strip(),
                "python": platform.python_version(), "platform": platform.platform(),
                "cpu": next(l.split(":",1)[-1].strip() for l in Path("/proc/cpuinfo").read_text().splitlines()
                            if l.startswith("model name")),
                "affinity": sorted(os.sched_getaffinity(0)),
                "incremental_samples":len(written),"runtime_samples":len(runtime),
                "traced_calls":sum(trace.values()),"options":"-O2 -fPIC, ELF link without LTO",
                "layouts":summaries}
    (output / "summary.json").write_text(json.dumps(metadata,indent=2)+"\n")
    print(json.dumps(metadata,indent=2))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--clang", default="clang")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="module-boundary-") as work:
        experiment(load_fixture(FIXTURE), args.clang, args.output, Path(work))
