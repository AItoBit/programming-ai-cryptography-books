"""Observe Gradle task states and compare real clean and incremental outputs."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
D = json.loads((ROOT / "data/design.json").read_text())
GRAPH = {"factor": {"factor.src"}, "bias": {"bias.src"}, "app": {"factor", "bias"}}
TASKS = {"factor": ":factor:compileFragment", "bias": ":bias:compileFragment", "app": ":app:assembleLab"}
FACTOR = Path("factor/src/value.txt")
ARTIFACT = Path("app/build/distribution/bundle.json")


def affected(changes):
    dirty = set(changes)
    for node, predecessors in GRAPH.items():
        if dirty & predecessors:
            dirty.add(node)
    return dirty & GRAPH.keys()


def invoke(gradle, project, evidence, name):
    result = subprocess.run(
        [gradle, "--offline", "--no-build-cache", "--console=plain", "--max-workers=2",
         "-p", str(project), ":app:assembleLab"], capture_output=True, text=True, timeout=150,
    )
    (evidence / f"{name}.log").write_text(result.stdout + result.stderr)
    if result.returncode:
        print(result.stdout + result.stderr, file=sys.stderr)
        result.check_returncode()
    states = {}
    for line in result.stdout.splitlines():
        match = re.fullmatch(r"> Task (\S+)(?: (.+))?", line)
        if match and match[1] in TASKS.values():
            assert match[2] in (None, "UP-TO-DATE"), line
            states[match[1]] = match[2] or "EXECUTED"
    assert set(states) == set(TASKS.values()), result.stdout
    return sorted(key for key, task in TASKS.items() if states[task] == "EXECUTED")


def execute_app(project, factor):
    result = subprocess.run([sys.executable, str(project / "app/main.py"),
                             str(project / ARTIFACT), str(D["payload"])],
                            capture_output=True, text=True, check=True)
    assert int(result.stdout) == factor * D["payload"] + D["bias"], result.stdout
    return int(result.stdout)


def run(gradle, evidence, tmp):
    source = ROOT / "code/project"
    incremental, clean, bad = [tmp / name for name in ("incremental copy", "clean copy", "undeclared input copy")]
    for path in incremental, clean, bad:
        shutil.copytree(source, path)

    result = {}
    result["initial"] = invoke(gradle, incremental, evidence, "initial")
    assert result["initial"] == ["app", "bias", "factor"]
    result["initial_value"] = execute_app(incremental, D["first_factor"])
    result["warm"] = invoke(gradle, incremental, evidence, "warm")
    assert result["warm"] == []
    for path in incremental, clean:
        (path / FACTOR).write_text(f"{D['changed_factor']}\n")
    result["incremental"] = invoke(gradle, incremental, evidence, "incremental")
    assert result["incremental"] == sorted(affected({"factor.src"})) == ["app", "factor"]
    result["clean"] = invoke(gradle, clean, evidence, "clean")
    assert result["clean"] == ["app", "bias", "factor"]
    final = (incremental / ARTIFACT).read_bytes()
    assert final == (clean / ARTIFACT).read_bytes()
    result["incremental_value"] = execute_app(incremental, D["changed_factor"])
    (evidence / "clean-bundle.json").write_bytes(final)

    script = bad / "build.gradle"
    text = script.read_text()
    line = "        inputs.file(factor).withPathSensitivity(PathSensitivity.RELATIVE)\n"
    assert text.count(line) == 1
    script.write_text(text.replace(line, ""))
    invoke(gradle, bad, evidence, "mutant-initial")
    (bad / FACTOR).write_text(f"{D['changed_factor']}\n")
    result["undeclared"] = invoke(gradle, bad, evidence, "mutant-rebuild")
    assert result["undeclared"] == ["factor"]
    assert (bad / ARTIFACT).read_bytes() != final
    result["undeclared_value"] = execute_app(bad, D["first_factor"])
    assert [result[k] for k in ("initial_value", "incremental_value", "undeclared_value")] == [13, 17, 13]
    (evidence / "observations.json").write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, sort_keys=True))
    print("Six Gradle runs verified: minimal rebuild, clean byte parity and stale-input witness")


if __name__ == "__main__":
    gradle, output = sys.argv[1:]
    evidence = Path(output).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="build graph ") as name:
        os.environ["GRADLE_USER_HOME"] = str(Path(name) / "gradle-home")
        try:
            run(gradle, evidence, Path(name))
        finally:
            subprocess.run([gradle, "--stop"], capture_output=True, timeout=30, check=True)
