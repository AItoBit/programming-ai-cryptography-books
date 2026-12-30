"""Replay three scripted repair agents with an equal patch-attempt cap."""
import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import runpy
import subprocess
import tempfile

import adjudicate
import lower_suite
import upper_suite
from contracts import tasks

AGENTS = ("lower_first", "upper_first", "balanced")
BUDGET = 3
RULES = {
    "none": "scaled",
    "lower": "max(LOW, scaled)",
    "upper": "min(HIGH, scaled)",
    "complete": "min(HIGH, max(LOW, scaled))",
    "zero": "0",
}


def source(task, mode):
    return (f"LOW = {task.low}\nHIGH = {task.high}\nSCALE = {task.scale}\n\n"
            f"def repair(value):\n    scaled = value * SCALE\n    return {RULES[mode]}\n")


def candidates(agent, task):
    low, high = task.limits
    if agent == "lower_first":
        preferred = "complete" if task.scale == 3 else "lower"
    elif agent == "upper_first":
        preferred = "complete" if high - low >= 9 else "upper"
    else:
        preferred = "complete" if (high - low) % 2 == 0 else "none"
    return ("zero", preferred, "complete")


def git(repo, *args, stdin=None):
    command = ["git", "-C", str(repo), *args]
    env = dict(os.environ, GIT_AUTHOR_NAME="Benchmark", GIT_COMMITTER_NAME="Benchmark",
               GIT_AUTHOR_EMAIL="benchmark@example.invalid", GIT_COMMITTER_EMAIL="benchmark@example.invalid",
               GIT_AUTHOR_DATE="2026-12-30T00:00:00Z", GIT_COMMITTER_DATE="2026-12-30T00:00:00Z",
               GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
    return subprocess.run(command, input=stdin, text=True, capture_output=True,
                          check=True, env=env).stdout


def passes(program, examples):
    return all(program(x) == output for x, output in examples)


def run(out):
    out.mkdir(parents=True, exist_ok=True)
    scores, patches, disputes, reveal = [], [], [], []
    with tempfile.TemporaryDirectory(prefix="rank-suite-") as directory:
        root = Path(directory)
        for task in tasks():
            repo = root / str(task.number)
            repo.mkdir()
            code = repo / "repair.py"
            git(repo, "init", "--quiet", "--object-format=sha1", "--initial-branch=bench")
            baseline = source(task, "none")
            code.write_text(baseline, encoding="utf-8")
            git(repo, "add", "repair.py")
            git(repo, "commit", "--quiet", "-m", "Baseline")
            revision = git(repo, "rev-parse", "HEAD").strip()
            for agent in AGENTS:
                visible = [(-1, -task.scale), (1, task.scale)]
                accepted = None
                for attempt, option in enumerate(candidates(agent, task)[:BUDGET], 1):
                    code.write_text(source(task, option), encoding="utf-8")
                    patch = git(repo, "diff", "--no-ext-diff", "--", "repair.py")
                    code.write_text(baseline, encoding="utf-8")
                    if patch:
                        git(repo, "apply", "--check", "-", stdin=patch)
                        git(repo, "apply", "-", stdin=patch)
                    program = runpy.run_path(str(code))["repair"]
                    if accepted is None and passes(program, visible):
                        accepted = (attempt, patch, program)
                    code.write_text(baseline, encoding="utf-8")
                if accepted is None:
                    raise RuntimeError(f"no visible-pass patch for {task} {agent}")
                attempt, patch, program = accepted
                # Add a candidate identity using only the task and patch bytes.
                blind = hashlib.sha256(f"{task.number}\n{patch}".encode()).hexdigest()[:20]
                a, b = passes(program, lower_suite.examples(task)), passes(program, upper_suite.examples(task))
                scores.append((task.number, agent, BUDGET, attempt, int(a), int(b), blind))
                patches.append({"task": task.number, "baseline": revision, "blind": blind, "patch": patch})
                if a != b:
                    disputes.append((blind, task, program))
                    reveal.append((blind, agent, int(a), int(b)))
    unique = {}
    for blind, task, program in disputes:
        unique.setdefault(blind, (task, program))
    decisions = []
    for blind, (task, program) in sorted(unique.items()):
        witness = adjudicate.first_witness(task, program)
        decisions.append((blind, task.number, int(witness is None), *(witness or ("", "", ""))))
    write_csv(out/"scores.csv", ("task", "agent", "attempt_cap", "accepted_attempt", "suite_a", "suite_b", "blind"), scores)
    write_csv(out/"blind-decisions.csv", ("blind", "task", "checked_pass", "input", "expected", "actual"), decisions)
    write_csv(out/"reveal.csv", ("blind", "agent", "suite_a", "suite_b"), reveal)
    (out/"patches.jsonl").write_text("".join(json.dumps(row, sort_keys=True)+"\n" for row in patches), encoding="utf-8")
    print(f"{len(scores)} paired rows, {len(reveal)} disputed outcomes, {len(decisions)} unique blind verdicts")


def write_csv(path, headings, rows):
    with path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(headings)
        writer.writerows(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    run(parser.parse_args().out)
