"""Run a cross-language compatibility matrix against fixed versioned libraries."""
import argparse
import csv
import json
from pathlib import Path
import shlex
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent
VERSIONS = ("v1", "v2", "v3", "bridge")


def run(command):
    return subprocess.run([str(part) for part in command], capture_output=True,
                          text=True, timeout=12)


def succeeded(result):
    assert result.returncode == 0, (result.args, result.stdout, result.stderr)
    return result.stdout.strip()


def compile_java(javac, destination, *args):
    destination.mkdir(parents=True, exist_ok=True)
    return run([*javac, "--release", "21", "-Xlint:all", "-Werror",
                "-d", destination, *args])


def java_adapters(java, javac, work):
    library = {}
    for version in VERSIONS:
        target = work / f"library-{version}"
        succeeded(compile_java(javac, target, ROOT / "java" / version / "Pricing.java"))
        library[version] = target
    old = work / "old-binary"
    succeeded(compile_java(javac, old, "-cp", library["v1"], ROOT/"java"/"OldClient.java"))
    new = work / "new-binary"
    succeeded(compile_java(javac, new, "-cp", library["v3"], ROOT/"java"/"NewClient.java"))
    source = {}
    for version in VERSIONS:
        outcome = compile_java(javac, work/f"old-source-{version}", "-cp", library[version],
                               ROOT/"java"/"OldClient.java")
        if version == "v3":
            assert outcome.returncode != 0 and "cannot be applied to given types" in outcome.stderr
            source[version] = "compiler-rejected"
        else:
            succeeded(outcome)
            source[version] = "recompiled"
    old_client = lambda version: [*java,"-cp",f"{old}:{library[version]}","OldClient"]
    new_client = lambda version: [*java,"-cp",f"{new}:{library[version]}","NewClient"]
    return source, old_client, new_client, "NoSuchMethodError"


def script_adapters(runtime, language, look_for, suffix, syntax_check):
    for name in ("old_client","new_client"):
        succeeded(run([*runtime,syntax_check,ROOT/language/f"{name}.{suffix}"]))
    def client(name, version):
        return [*runtime,ROOT/language/f"{name}.{suffix}",ROOT/language/version/f"pricing.{suffix}"]
    source = {version:"syntax-accepted" for version in VERSIONS}
    return source, lambda v:client("old_client",v), lambda v:client("new_client",v), look_for


def oracle(cents, percent):
    if not 0 <= cents <= 1_000_000 or not 0 <= percent <= 100:
        return "domain-error", "domain-error"
    quotient, residue = divmod(cents * (100-percent), 100)
    return str(quotient),str(quotient + (residue != 0))


def verify(adapters, cases):
    table, outcomes, failures = [], [], []
    for language, (source, old, new, mismatch) in adapters.items():
        for version in VERSIONS:
            changed = valid = invalid = 0
            if version == "v3":
                result = run([*old(version),"199","25"])
                diagnostic = result.stdout + result.stderr
                assert result.returncode != 0 and mismatch in diagnostic
                failures.append(f"{language} v3 old client: {mismatch}")
                runtime = "linkage-rejected" if language == "java" else "call-rejected"
            else:
                runtime = "ran"
                for case in cases:
                    arguments = [case["cents"],case["percent"]]
                    expected = case["ceil"] if version == "v2" else case["floor"]
                    found = succeeded(run([*old(version),*arguments]))
                    assert expected == found, (language, version, case, found)
                    outcomes.append((language,version,"old",case["name"],expected,found))
                    invalid += found == "domain-error"
                    valid += found != "domain-error"
                    changed += found != case["floor"]
            table.append((language,version,source[version],runtime,valid,invalid,changed))
        for version in ("v3","bridge"):
            for case in cases:
                arguments = [case["cents"],case["percent"]]
                for mode in ("floor","ceil"):
                    expected = case[mode]
                    found = succeeded(run([*new(version),*arguments,mode]))
                    assert expected == found, (language, version, case, mode, found)
                    outcomes.append((language,version,mode,case["name"],expected,found))
            assert succeeded(run([*new(version),"200","25","nearest"])) == "domain-error"
            outcomes.append((language,version,"invalid-policy","exact","domain-error","domain-error"))
    return table, outcomes, failures


def write(path, names, rows):
    with path.open("w", newline="") as stream:
        writer=csv.writer(stream,lineterminator="\n")
        writer.writerow(names)
        writer.writerows(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--java", default="java")
    parser.add_argument("--javac", default="javac")
    parser.add_argument("--ruby", default="ruby --disable-gems")
    parser.add_argument("--php", default="php -n")
    parser.add_argument("--output", required=True, type=Path)
    args=parser.parse_args()
    commands={k:shlex.split(getattr(args,k)) for k in ("java","javac","ruby","php")}
    with (ROOT.parent/"data/cases.csv").open(newline="") as stream:
        cases=list(csv.DictReader(stream))
    for c in cases:
        assert (c["floor"],c["ceil"]) == oracle(int(c["cents"]),int(c["percent"]))
    with tempfile.TemporaryDirectory(prefix="versions-07p-") as temp:
        adapters={
            "java":java_adapters(commands["java"],commands["javac"],Path(temp)),
            "ruby":script_adapters(commands["ruby"],"ruby","ArgumentError","rb","-c"),
            "php":script_adapters(commands["php"],"php","ArgumentCountError","php","-l"),
        }
        version_rows,outcome_rows,failures=verify(adapters,cases)
    args.output.mkdir(parents=True,exist_ok=True)
    write(args.output/"matrix.csv",["language","library","old_source_check","old_execution",
                                    "valid_cases","invalid_cases","behavior_changes"],version_rows)
    write(args.output/"observations.csv",["language","library","call","case","expected","actual"],outcome_rows)
    versions={}
    for name,command in commands.items():
        switch="-version" if name in ("java","javac") else "--version"
        result=run([*command,switch])
        assert result.returncode==0
        versions[name]=(result.stdout+result.stderr).strip()
    (args.output/"versions.json").write_text(json.dumps(versions,indent=2)+"\n")
    for diagnostic in failures: print(diagnostic)
    print(f"{len(version_rows)} compatibility cells and {len(outcome_rows)} exact result assertions passed.")
