"""Executable solutions using the checked-in LLVM programs."""
import argparse
import csv
from collections import Counter
import json
from pathlib import Path
import tempfile

from lowering import Build
from run import candidates, engine, FIXTURE, load_fixture, work_reference, change
from analyze import paired_ratio


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--clang", default="clang")
    args = parser.parse_args()
    data = Path(__file__).resolve().parents[1] / "data"
    spec = load_fixture(FIXTURE)
    trace = Counter()
    for row in csv.DictReader((data / "traces.csv").open()):
        trace[row["caller"], row["callee"]] = int(row["count"])
    records = json.loads((data / "history.json").read_text())
    choices, pairs = candidates(spec, trace, records)
    weight = next(w for a,b,h,t,w in pairs if (a,b) == ("decode","lookup"))
    assert weight == 95
    assert len(choices) == 10 and choices[0] == (67, ("decode","lookup","format"))
    cutoff, first = choices[0]
    for score, group in choices:
        assert cutoff <= score
        complement = {node["name"] for node in spec["nodes"]} - set(group)
        assert score == sum(w for a,b,h,t,w in pairs if (a in complement) != (b in complement))
    for group in (first, spec["human_first_module"]):
        modules_for_edit = [int(bool(set(group) & set(row["changed"]))) +
                            int(bool(set(row["changed"]) - set(group)))
                            for row in records if row["phase"] == "held_out"]
        assert sum(modules_for_edit) == 8
    assert paired_ratio(data / "runtime.csv")[0] == 9
    assert paired_ratio(data / "incremental.csv")[0] == 54

    for changed in spec["training_commits"]:
        spec = change(spec, changed)
    with tempfile.TemporaryDirectory(prefix="exercise-06f-") as working:
        for label in ("human", "combined", "history-only"):
            sources = {p.stem: p.read_text() for p in sorted((data / "llvm" / label).glob("*.ll"))}
            artifact, compiled = Build(args.clang, Path(working) / label).update(sources)
            assert len(compiled) == 3
            compiled_work = engine(artifact).work
            for mode, answer in enumerate((28, 2, 9)):
                assert work_reference(spec, mode, 1, 3) == answer
                assert compiled_work(1, 3, mode) == answer
            assert compiled_work(0, 3, 3) == 0
    print("Edge weight, all ten cuts, three LLVM layouts, holdout counts and paired analysis passed.")
