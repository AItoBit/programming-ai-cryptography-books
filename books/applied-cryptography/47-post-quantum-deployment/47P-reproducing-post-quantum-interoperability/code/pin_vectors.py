"""Extract only the selected published groups from offline upstream fixture files."""
import argparse
import gzip
import json
from pathlib import Path

GROUPS = [
    ("ML-KEM-encapDecap-FIPS203", 5, "ML-KEM-768", "kem", ("dk", "c"), "k"),
    ("ML-DSA-sigVer-FIPS204", 3, "ML-DSA-65", "dsa", ("pk", "message", "context", "signature"), "testPassed"),
]


def extract(directory, group, name, kind, inputs, result):
    def group_at(filename):
        doc = json.loads((directory/filename).read_text())
        return next(g for g in doc["testGroups"] if g["tgId"] == group)
    before = group_at("prompt.json")
    after = group_at("expectedResults.json")
    if before.get("parameterSet") != name:
        raise ValueError("unexpected parameter set")
    if kind == "dsa" and (before["signatureInterface"], before["preHash"]) != ("external", "pure"):
        raise ValueError("expected pure, external signing format")
    if kind == "kem" and before["function"] != "decapsulation":
        raise ValueError("expected decapsulation")
    expected = {r["tcId"]: r[result] for r in after["tests"]}
    if set(expected) != {x["tcId"] for x in before["tests"]}:
        raise ValueError("prompt and result IDs differ")
    return [dict(kind=kind, tcId=t["tcId"], **{k: t[k] for k in inputs},
                 expected=expected[t["tcId"]]) for t in before["tests"]]


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("upstream", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    rows = [row for directory, *params in GROUPS for row in extract(args.upstream/directory, *params)]
    payload = "".join(json.dumps(row, separators=(",", ":"))+"\n" for row in rows)
    args.output.write_bytes(gzip.compress(payload.encode("ascii"), mtime=0))
