"""Replay tests on actually archived Git commits. Changes are synthetic."""
import csv
import io
import json
import os
from pathlib import Path
import resource
import sqlite3
import statistics
import subprocess
import sys
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parents[1]
D = json.loads((ROOT / "data/changes.json").read_text())
TESTS = ("labels", "numeric", "smoke")
POLICIES = ("full", "narrow", "fallback")
SELECT = (ROOT / "code/select.sql").read_text()
REPORT = (ROOT / "code/report.sql").read_text()


def git(repo, *args):
    return subprocess.check_output(["git", "-C", str(repo), *args])


def snapshot(repo, path, ordinal):
    git(repo, "add", "--", path)
    stamp = f"2026-01-01T00:{ordinal:02d}:00+00:00"
    env = dict(os.environ, GIT_AUTHOR_DATE=stamp, GIT_COMMITTER_DATE=stamp)
    subprocess.run(["git", "-C", str(repo), "-c", "user.name=CI Lab", "-c",
                    "user.email=lab@example.invalid", "commit", "-q", "-m", f"fixture {ordinal}"],
                   env=env, check=True)
    revision = git(repo, "rev-parse", "HEAD").decode().strip()
    if ordinal:
        paths = git(repo, "diff-tree", "--no-commit-id", "--name-only", "-r", revision).decode().splitlines()
        assert paths == [path]
    return revision


def export(repo, revision, work):
    work.mkdir()
    with tarfile.open(fileobj=io.BytesIO(git(repo, "archive", revision))) as t:
        t.extractall(work, filter="data")


def child_cpu():
    p = resource.getrusage(resource.RUSAGE_CHILDREN)
    return round((p.ru_utime + p.ru_stime) * 1_000_000_000)


def suite(work, names):
    outcomes = {}
    before = child_cpu()
    for name in names:
        p = subprocess.run([sys.executable, str(ROOT / "code/case_runner.py"), str(work), name],
                           capture_output=True, text=True, check=True,
                           env=dict(os.environ, PYTHONDONTWRITEBYTECODE="1"))
        state = p.stdout.strip()
        assert state in ("pass", "fail"), state
        outcomes[name] = state == "fail"
    return outcomes, child_cpu() - before


def run(tmp, evidence):
    conn = sqlite3.connect(evidence / "replay.sqlite")
    conn.executescript("""
        CREATE TABLE edits(step INTEGER PRIMARY KEY, sha TEXT UNIQUE, path TEXT);
        CREATE TABLE tests(name TEXT PRIMARY KEY);
        CREATE TABLE train(step INTEGER, name TEXT, failed INTEGER, PRIMARY KEY(step,name));
        CREATE TABLE replay(step INTEGER, policy TEXT, cpu_ns INTEGER, missed INTEGER,
                            test_count INTEGER, PRIMARY KEY(step,policy));
    """)
    conn.executemany("INSERT INTO tests VALUES(?)", [(x,) for x in TESTS])
    repo = tmp / "fixture repo"
    repo.mkdir()
    git(repo, "init", "-q", "-b", "main")
    for path, value in D["initial"].items():
        (repo / path).write_text(value)
    snapshot(repo, ".", 0)
    rows = []
    for ordinal, (path, content) in enumerate(D["changes"], 1):
        (repo / path).write_text(content)
        revision = snapshot(repo, path, ordinal)
        conn.execute("INSERT INTO edits VALUES(?,?,?)", (ordinal, revision, path))
        rows.append((ordinal, revision, path))
    with (evidence / "commits.csv").open("w", newline="") as output:
        w = csv.writer(output); w.writerow(("step", "git_commit", "changed_path")); w.writerows(rows)

    for ordinal, revision, path in rows[:D["cutoff"]]:
        work = tmp / f"train-{ordinal}"
        export(repo, revision, work)
        results, _ = suite(work, TESTS)
        conn.executemany("INSERT INTO train VALUES(?,?,?)", [(ordinal, n, int(f)) for n, f in results.items()])
    conn.commit()

    with (evidence / "replicates.csv").open("w", newline="") as out:
        wr = csv.writer(out)
        wr.writerow(("step", "policy", "replicate", "cpu_ns", "selected", "failed"))
        for ordinal, revision, path in rows[D["cutoff"]:]:
            work = tmp / f"holdout-{ordinal}"
            export(repo, revision, work)
            plan = {"full": TESTS}
            for name in ("narrow", "fallback"):
                plan[name] = tuple(x[0] for x in conn.execute(
                    SELECT, {"cutoff": D["cutoff"], "path": path, "fallback": int(name == "fallback")}))
            assert set(plan["narrow"]) <= set(plan["fallback"]) <= set(TESTS)
            observed, timings = {}, {name: [] for name in POLICIES}
            for i in range(D["repeats"]):
                for policy in POLICIES[i:] + POLICIES[:i]:
                    results, cpu = suite(work, plan[policy])
                    assert results == observed.setdefault(policy, results)
                    timings[policy].append(cpu)
                    wr.writerow((ordinal, policy, i, cpu, " ".join(plan[policy]),
                                 " ".join(k for k, v in results.items() if v)))
            failures = {k for k, v in observed["full"].items() if v}
            for policy in POLICIES:
                assert all(v == observed["full"][k] for k, v in observed[policy].items())
                misses = len(failures - set(plan[policy]))
                conn.execute("INSERT INTO replay VALUES(?,?,?,?,?)",
                             (ordinal, policy, int(statistics.median(timings[policy])),
                              misses, len(plan[policy])))
    conn.commit()
    cursor = conn.execute(REPORT)
    summary = [dict(zip((d[0] for d in cursor.description), row, strict=True)) for row in cursor]
    assert {r["policy"]: r["missed"] for r in summary} == {"full": 0, "narrow": 1, "fallback": 0}
    assert conn.execute("SELECT count(*) FROM train WHERE step>?", (D["cutoff"],)).fetchone()[0] == 0
    assert conn.execute("SELECT missed FROM replay WHERE step=7 AND policy='narrow'").fetchone()[0] == 1
    (evidence / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    print(f"SQLite {sqlite3.sqlite_version}; 4 training commits; 6 replay commits; 3 independent child pairs per policy")
    print(json.dumps(summary))
    conn.close()


if __name__ == "__main__":
    output = Path(sys.argv[1]).resolve()
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="selection lab ") as temp:
        run(Path(temp), output)
