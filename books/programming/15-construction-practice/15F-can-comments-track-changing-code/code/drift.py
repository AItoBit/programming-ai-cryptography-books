"""Execute only the authored Python and doctest fixtures in this volume."""
import csv
import doctest
from io import StringIO
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]


def git(repo, *args, env=None):
    return subprocess.run(
        ["git", "-C", str(repo), *args], text=True, check=True,
        stdout=subprocess.PIPE, env=env,
    ).stdout


def make_history(repo):
    repo.mkdir()
    git(repo, "init", "-q", "--initial-branch=main")
    git(repo, "config", "core.autocrlf", "false")
    git(repo, "config", "user.name", "Documentation Laboratory")
    git(repo, "config", "user.email", "lab@example.invalid")
    revisions = json.loads((ROOT / "data/revisions.json").read_text())
    for i, (name, program, guide) in enumerate(revisions):
        (repo / "clamp.py").write_text(program, encoding="utf-8")
        (repo / "guide.txt").write_text(guide, encoding="utf-8")
        git(repo, "add", "--", "clamp.py", "guide.txt")
        # Fixed synthetic dates make the example history reproducible.
        stamp = f"2000-01-01T00:{i:02d}:00+00:00"
        env = dict(os.environ, GIT_AUTHOR_DATE=stamp, GIT_COMMITTER_DATE=stamp)
        git(repo, "commit", "-qm", name, "--no-gpg-sign", env=env)
    return [row.split(" ", 1) for row in git(repo, "log", "--reverse", "--format=%H %s").splitlines()]


def evaluate(repo, revision):
    filename = f"{revision}:clamp.py"
    namespace = {}
    exec(compile(git(repo, "show", filename), filename, "exec"), namespace)
    guide = git(repo, "show", f"{revision}:guide.txt")
    diagnostic = StringIO()
    test = doctest.DocTestParser().get_doctest(
        guide, namespace, "guide", f"{revision}:guide.txt", 0
    )
    if not test.examples:
        raise ValueError(f"no linked examples in {revision}")
    result = doctest.DocTestRunner().run(test, out=diagnostic.write)
    return result, diagnostic.getvalue()


def run(repo, evidence):
    commits = make_history(repo)
    raw = [(rev, name, *evaluate(repo, rev)) for rev, name in commits]
    with (ROOT / "data/readings.csv").open(newline="") as file:
        reviews = {row["revision"]: row for row in csv.DictReader(file)}
    assert set(reviews) == {name for _, name, *_ in raw}
    labels = {(False, False): "TN", (False, True): "FP",
              (True, False): "FN", (True, True): "TP"}
    observations = {}
    with (evidence / "observations.csv").open("w", newline="") as table, \
         (evidence / "diagnostics.txt").open("w") as log:
        out = csv.writer(table)
        out.writerow(["git_revision", "case", "attempted", "failed", "reading_disagreement", "label"])
        for rev, name, result, diagnostics in raw:
            verdict = bool(int(reviews[name]["disagreement"]))
            classification = labels[(verdict, result.failed > 0)]
            observations[name] = classification
            out.writerow([rev, name, result.attempted, result.failed, int(verdict), classification])
            log.write(f"{name} {rev}\n{diagnostics or 'no example failure'}\n")
    return observations, raw


def check_solutions(observations, raw):
    assert observations == {
        "base": "TN", "upper-regression": "TP", "upper-repair": "TN",
        "prose-only": "FN", "boundary-example": "TP", "presentation": "FP",
        "complete-repair": "TN",
    }
    reports = {name: (result, diagnostic) for _, name, result, diagnostic in raw}
    assert reports["base"][0] == doctest.TestResults(0, 1)
    assert "Expected:\n    3\nGot:\n    2\n" in reports["upper-regression"][1]
    assert reports["prose-only"][0] == doctest.TestResults(0, 1)
    assert reports["boundary-example"][0] == doctest.TestResults(1, 2)
    assert "Expected:\n    03\nGot:\n    3\n" in reports["presentation"][1]
    assert int("03") == int("3")
    counts = {label: list(observations.values()).count(label) for label in ("TP", "FP", "FN", "TN")}
    print(f"{len(raw)} Git snapshots; {sum(r.attempted for _, _, r, _ in raw)} examples")
    print(" ".join(f"{name}={count}" for name, count in counts.items()))


if __name__ == "__main__":
    check_solutions(*run(Path(sys.argv[1]), Path(sys.argv[2])))
