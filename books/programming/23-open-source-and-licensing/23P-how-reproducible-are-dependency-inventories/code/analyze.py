"""Use a controlled name-and-version projection to compare tool boundaries."""
from importlib import metadata
from pathlib import Path
import csv
import json
import sys
import tomllib

CANDIDATES = [
    ("go", "example.test/used", "v1.0.0", "vendored"),
    ("go", "example.test/extra", "v1.0.0", "optional"),
    ("go", "example.test/gen", "v1.0.0", "generated import"),
    ("rust", "rs-core", "1.0.0", "vendored"),
    ("rust", "rs-extra", "1.0.0", "optional"),
    ("python", "py-base", "1.0", "on-disk base distribution"),
    ("python", "py-extra", "1.0", "optional declaration"),
    ("python", "py-rendered", "0.5", "generated distribution fixture"),
]


def go_set(file):
    return {tuple(line.split(",")) for line in file.read_text().splitlines() if line.strip()}


def cargo_set(file):
    native = json.loads(file.read_text())
    graph = native["resolve"]
    root = graph["root"]
    nodes = {row["id"]: row["dependencies"] for row in graph["nodes"]}
    if root is None or root not in nodes:
        raise ValueError("expected a resolved root package")
    reached = set()
    pending = list(nodes[root])
    while pending:
        package = pending.pop()
        if package not in reached:
            reached.add(package)
            pending.extend(nodes[package])
    return {(p["name"], p["version"]) for p in native["packages"]
            if p["id"] in reached and p["id"] != root}


def python_set(file, optional):
    project = tomllib.loads(file.read_text())["project"]
    values = project["dependencies"]
    if optional:
        values += project["optional-dependencies"]["extra"]
    return {tuple(requirement.split("==")) for requirement in values}


def syft_set(file):
    return {(p["name"], p["version"]) for p in json.loads(file.read_text())["artifacts"]}


def canonical(eco, name, version):
    if eco == "go":
        version = version.removeprefix("v")
    return name, version


def execute(folder, raw, index):
    def result(tool):
        suffix = "txt" if tool.startswith("go-") else "json"
        return raw / f"{tool}-{index}.{suffix}"

    loaded = {
        "go": go_set(result("go-default")),
        "rust": cargo_set(result("cargo-default")),
        "python": python_set(folder / "python/pyproject.toml", optional=False),
    }
    enabled = {
        "go": go_set(result("go-extra")),
        "rust": cargo_set(result("cargo-extra")),
        "python": python_set(folder / "python/pyproject.toml", optional=True),
    }
    installed = {(d.metadata["Name"], d.version)
                 for d in metadata.distributions(path=[str(folder / "python/site")])}
    scan = {eco: syft_set(result(f"syft-{eco}")) for eco in loaded}
    rows = []
    for eco, name, version, category in CANDIDATES:
        key = (name, version)
        syft_match = canonical(eco, *key) in {canonical(eco, *row) for row in scan[eco]}
        rows.append((eco, name, version, category, int(key in loaded[eco]),
                     int(key in enabled[eco]), int(key in installed) if eco == "python" else "",
                     int(syft_match)))
    return rows, scan


if __name__ == "__main__":
    frozen, raw = map(Path, sys.argv[1:3])
    rows, scan = execute(frozen, raw, 1)
    assert (rows, scan) == execute(frozen, raw, 2)
    assert [r[4:6] for r in rows] == [(1,1),(0,1),(1,1),(1,1),(0,1),(1,1),(0,1),(0,0)], rows
    assert [r[6] for r in rows if r[0] == "python"] == [1,0,1]
    with Path("data/comparison.csv").open("w", newline="") as out:
        writer = csv.writer(out, lineterminator="\n")
        writer.writerow(("ecosystem", "name", "version", "category", "native_default",
                         "native_enabled", "python_on_disk", "syft_directory"))
        writer.writerows(rows)
    with Path("data/syft-identities.csv").open("w", newline="") as out:
        writer = csv.writer(out, lineterminator="\n")
        writer.writerow(("ecosystem", "name", "version"))
        writer.writerows((eco, name, version) for eco in scan for name, version in sorted(scan[eco]))
    print("Native and Syft identity projections agreed on both executions of the comparison.")
    print(Path("data/comparison.csv").read_text(), end="")
