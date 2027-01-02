"""Construct curated artifacts and compare recorded file reads with labels."""
from dataclasses import dataclass
from hashlib import sha256
import csv
import json
from pathlib import Path
import re
import sys


@dataclass
class Build:
    sources: dict
    steps: dict
    target: str

    def validate(self):
        if self.target not in self.steps or self.sources.keys() & self.steps.keys():
            raise ValueError("require a generated target and disjoint node types")
        for node in self.sources.keys() | self.steps.keys():
            if not re.fullmatch(r"[a-z][a-z0-9_]*", node):
                raise ValueError("invalid fixture node")
        all_nodes = self.sources.keys() | self.steps.keys()
        active, done = set(), set()

        def visit(node):
            if node not in all_nodes:
                raise ValueError("unknown input")
            if node in active:
                raise ValueError("cyclic build")
            if node in done:
                return
            active.add(node)
            for item in self.steps.get(node, ()):
                visit(item)
            active.remove(node)
            done.add(node)

        for node in self.steps:
            visit(node)

    def generate(self, directory):
        self.validate()
        directory.mkdir(parents=True, exist_ok=True)
        edge = set()
        done = set(self.sources)
        for name, (_, contents) in self.sources.items():
            (directory / f"{name}.txt").write_text(contents + "\n")

        def make(product):
            if product in done:
                return
            content = []
            for dependency in self.steps[product]:
                make(dependency)
                content.append((directory / f"{dependency}.txt").read_text())
                edge.add((product, dependency))
            (directory / f"{product}.txt").write_text("".join(content))
            done.add(product)

        make(self.target)
        return edge


def leaf_reachability(target, sources, edges):
    neighbors = {}
    for product, dependency in edges:
        neighbors.setdefault(product, set()).add(dependency)
    seen, stack = set(), list(neighbors.get(target, ()))
    while stack:
        item = stack.pop()
        if item not in seen:
            seen.add(item)
            stack.extend(neighbors.get(item, ()))
    return set(sources) & seen


def write_facts(file, rows):
    with file.open("w", newline="") as out:
        writer = csv.writer(out, delimiter="\t", lineterminator="\n")
        writer.writerows(rows)


def run():
    fixtures = json.loads(Path("code/fixtures.json").read_text())
    root = Path("data")
    with (root / "summary.csv").open("w", newline="") as file:
        out = csv.writer(file, lineterminator="\n")
        out.writerow(("build", "observed", "predicted", "extra", "missing", "artifact_sha256"))
        for name, fixture in fixtures.items():
            build = Build(fixture["sources"], fixture["steps"], fixture["target"])
            path = root / name
            path.mkdir(exist_ok=True)
            edges = build.generate(path / "files")
            observed = leaf_reachability(build.target, build.sources, edges)
            coarse = {name for name, (label, _) in build.sources.items() if label in fixture["labels"]}
            extra, missing = coarse - observed, observed - coarse
            assert observed == set(fixture["expected"])
            assert extra == set(fixture["extra"])
            assert missing == set(fixture["missing"])
            write_facts(path / "Edge.facts", sorted(edges))
            write_facts(path / "Source.facts", [(node,) for node in sorted(build.sources)])
            write_facts(path / "Target.facts", [(build.target,)])
            write_facts(path / "expected.tsv", [(node,) for node in sorted(observed)])
            write_facts(path / "coarse.tsv", [(node,) for node in sorted(coarse)])
            digest = sha256((path / "files" / f"{build.target}.txt").read_bytes()).hexdigest()
            out.writerow((name, len(observed), len(coarse), len(extra), len(missing), digest))


if __name__ == "__main__":
    Path("data").mkdir(exist_ok=True)
    run()
