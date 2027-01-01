"""Make signed synthetic graphs in an explicit service-free Sigstore profile."""
import argparse
import contextlib
from copy import deepcopy
import csv
import hashlib
from itertools import product
import json
import os
from pathlib import Path
import secrets
import subprocess
from tempfile import TemporaryDirectory

from graph import decision

VARIANTS = ("current", "old-version", "other-content", "both")


def canonical_for_fixture(obj):
    # A reproducible fixture encoding. Verification still operates on exact supplied bytes.
    return (json.dumps(obj, sort_keys=True, ensure_ascii=True, separators=(",", ":"))+"\n").encode()


def ref(name, version, data):
    return {"name": name, "version": version, "sha256": hashlib.sha256(data).hexdigest()}


def diverge(reference, kind):
    result = dict(reference)
    if kind in ("old-version", "both"):
        result["version"] -= 1
    if kind in ("other-content", "both"):
        result["sha256"] = hashlib.sha256(b"alternate "+reference["name"].encode()).hexdigest()
    return result


def fixtures():
    model, data = ref("model", 2, b"fixed model v2\n"), ref("dataset", 2, b"fixed dataset v2\n")
    cases = []
    for mv, dv in product(VARIANTS, repeat=2):
        report = {"id":"evaluation", "model":diverge(model,mv), "dataset":diverge(data,dv),
                  "metric":"accuracy", "value_basis_points":8742}
        cases.append((f"{mv}--{dv}", "accepted" if (mv,dv)==("current","current") else "stale",
                      {"schema":1,"model":model,"dataset":data,"reports":[report]}))
    good = cases[0][2]
    mixed = deepcopy(good)
    mixed["reports"].append({**deepcopy(cases[1][2]["reports"][0]), "id":"old-evaluation"})
    duplicates = deepcopy(good)
    duplicates["reports"].append(deepcopy(good["reports"][0]))
    old_root = deepcopy(good)
    old_root["model"] = diverge(model, "old-version")
    old_root["reports"][0]["model"] = old_root["model"]
    cases += [("mixed-reports", "stale", mixed),
              ("older-signed-root", "stale", old_root),
              ("duplicate-id", "malformed", duplicates),
              ("no-report", "malformed", {**good, "reports":[]})]
    return {"model":model,"dataset":data}, cases


def main(binary, output):
    output.mkdir(parents=True, exist_ok=True)
    policy, cases = fixtures()
    policy_bytes = canonical_for_fixture(policy)
    (output/"current.json").write_bytes(policy_bytes)
    (output/"model.bin").write_bytes(b"fixed model v2\n")
    (output/"dataset.bin").write_bytes(b"fixed dataset v2\n")
    results = []
    with TemporaryDirectory(prefix="eval-graph-") as directory:
        work = Path(directory)
        env = {**os.environ, "COSIGN_PASSWORD": secrets.token_hex(20)}

        def cosign(*arguments):
            subprocess.run([str(binary), "--timeout", "12s", *arguments], env=env, cwd=work,
                           stdin=subprocess.DEVNULL, capture_output=True, timeout=15, check=True)
        cosign("signing-config","create","--out","profile.json")
        cosign("generate-key-pair")
        public = (work/"cosign.pub").read_bytes()
        cosign("generate-key-pair","--output-key-prefix","other")
        (output/"lab.pub").write_bytes(public)
        (output/"other.pub").write_bytes((work/"other.pub").read_bytes())
        (output/"local-profile.json").write_bytes((work/"profile.json").read_bytes())
        for name, expected, graph in cases:
            payload = canonical_for_fixture(graph)
            (work/"graph.json").write_bytes(payload)
            cosign("sign-blob", "--key", "cosign.key", "--signing-config", "profile.json",
                   "--bundle", "signature.json", "--yes", "graph.json")
            signed = (work/"signature.json").read_bytes()
            actual = decision(payload,signed,public,policy_bytes)
            results.append((name,expected,actual))
            (output/(name+".graph.json")).write_bytes(payload)
            (output/(name+".sigstore.json")).write_bytes(signed)
        sample = output/"current--current.graph.json"
        bundle = output/"current--current.sigstore.json"
        # Whitespace is semantically immaterial but changes the authenticated bytes.
        results.append(("modified-bytes","signature-failure",
                        decision(sample.read_bytes()+b" ",bundle.read_bytes(),public,policy_bytes)))
        results.append(("different-key","signature-failure",
                        decision(sample.read_bytes(),bundle.read_bytes(),(output/"other.pub").read_bytes(),policy_bytes)))
    with (output/"matrix.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["case","expected","observed"])
        writer.writerows(results)
    failures = [r for r in results if r[1]!=r[2]]
    print(f"{len(results)-len(failures)}/{len(results)} decisions matched the predeclared case labels")
    if failures:
        raise SystemExit(f"unexpected decisions: {failures}")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--cosign", type=Path, required=True)
    cli.add_argument("--output", type=Path, required=True)
    opt = cli.parse_args()
    main(opt.cosign.resolve(),opt.output.resolve())
