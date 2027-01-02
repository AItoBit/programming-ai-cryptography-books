"""Replay one property corpus against Python, Haskell and Scala."""
import argparse
import json
from pathlib import Path
import random
import re
import subprocess

KEY = re.compile(r"[a-z]+")
LOW, HIGH = -(2**31), 2**31 - 1


def valid(row):
    return (
        isinstance(row["key"], str) and KEY.fullmatch(row["key"]) is not None
        and isinstance(row["groups"], list)
        and all(isinstance(g, list) and all(type(n) is int and LOW <= n <= HIGH for n in g)
                for g in row["groups"])
    )


def wire(row):
    return "|".join([row["key"], str(len(row["groups"]))]
                    + [",".join(map(str, g)) for g in row["groups"]])


def unwire(data):
    key, count, *parts = data.split("|")
    if count != str(len(parts)):
        raise ValueError("wrong group count")
    row = {"key": key, "groups": [[int(n) for n in a.split(",")] if a else [] for a in parts]}
    if not valid(row):
        raise ValueError("value outside wire domain")
    return row


def native(row):
    if not valid(row):
        return None
    encoded = wire(row)
    assert unwire(encoded) == row
    assert json.loads(json.dumps(row)) == row
    return [row, encoded]


def violates(row):
    # Deliberate defect: empties disappear after a supposedly lossless normalization.
    return [g for g in row["groups"] if g] != row["groups"]


def shrink(row):
    groups = row["groups"]
    if not violates(row):
        raise ValueError("initial case does not fail")
    trace = [groups]
    while True:
        for i in range(len(groups)):
            trial = groups[:i] + groups[i + 1:]
            if violates({"groups": trial}):
                groups = trial
                trace.append(groups)
                break
        else:
            return trace


def run(args):
    fixture = json.loads(args.fixture.read_text())
    rng = random.Random(fixture["seed"])
    corpus = fixture["valid"] + [
        {"key": rng.choice(["a", "b", "wide"]),
         "groups": [[rng.choice([LOW, HIGH, rng.randrange(-20, 21)])
                     for _ in range(rng.randrange(5))] for _ in range(rng.randrange(5))]}
        for _ in range(250)
    ] + fixture["invalid"]
    expected = [native(row) for row in corpus]
    text = "".join(json.dumps(r, separators=(",", ":")) + "\n" for r in corpus)
    print(f"seed={fixture['seed']} valid={sum(x is not None for x in expected)} invalid={expected.count(None)}")
    for name, command in (("Haskell", [args.haskell]), ("Scala", ["java", "-cp", args.classpath, "Pipeline"])):
        process = subprocess.run(command, input=text, text=True, check=True,
                                 capture_output=True, timeout=90)
        outputs = [json.loads(x) for x in process.stdout.splitlines()]
        for i, (actual, want) in enumerate(zip(outputs, expected, strict=True)):
            if actual != want:
                raise AssertionError((name, i, corpus[i], want, actual))
        print(f"{name}: {len(outputs)} checked against the Python JSON and counted wire reference")
    assert wire(corpus[0]) == "a|0"
    assert wire(corpus[1]) == "a|1|"
    assert unwire("a|2||0") == {"key": "a", "groups": [[], [0]]}
    for malformed in ("a|2|", "x|1|2147483648"):
        try:
            unwire(malformed)
        except ValueError:
            pass
        else:
            raise AssertionError(malformed)
    trace = shrink(fixture["shrink"])
    assert trace[-1] == [[]] and len(trace) == 4
    assert not violates({"groups": []})
    diagnoses = ["identifier contains the field separator", "integer exceeds signed 32-bit"]
    evidence = {"seed": fixture["seed"], "shrink_trace": trace,
                "invalid_assumptions": diagnoses,
                "records": [{"input": r, "result": x} for r, x in zip(corpus, expected, strict=True)]}
    args.evidence.write_text(json.dumps(evidence, indent=2) + "\n")
    print(f"shrink group counts: {[len(g) for g in trace]}; minimal counterexample has one empty group")
    print("; ".join(diagnoses))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("haskell")
    parser.add_argument("classpath")
    parser.add_argument("fixture", type=Path)
    parser.add_argument("evidence", type=Path)
    run(parser.parse_args())
