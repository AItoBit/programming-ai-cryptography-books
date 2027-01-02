"""Generate finite cases, compare Java with independent Python, and score fixed prefixes."""
import calendar
import csv
from datetime import date
from itertools import groupby, product
import json
from pathlib import Path
import random
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
DESIGN = json.loads((ROOT / "data/design.json").read_text())
FAMILIES = {
    "calendar": [("century", "leap"), ("cal-eq", "leap"), ("april", "days"), ("zero-day", "ordinal")],
    "text": [("missing-head", "runs"), ("text-eq", "runs"), ("forget-tail", "longest"), ("short-count", "count-a")],
}
EQUIVALENT = {"cal-eq", "text-eq"}


def cases():
    for y in DESIGN["years"]:
        yield "calendar", f"leap|{y}", int(calendar.isleap(y))
        for m in range(1, 13):
            yield "calendar", f"days|{y}|{m}", calendar.monthrange(y, m)[1]
            for d in (1, calendar.monthrange(y, m)[1]):
                yield "calendar", f"ordinal|{y}|{m}|{d}", date(y, m, d).timetuple().tm_yday
    for length in range(DESIGN["max_text_length"] + 1):
        for chars in product("ab", repeat=length):
            word = "".join(chars)
            grouped = [list(members) for _, members in groupby(chars)]
            for operation, expected in (("runs", len(grouped)),
                                        ("longest", max(map(len, grouped), default=0)),
                                        ("count-a", word.count("a"))):
                yield "text", f"{operation}|{word}", expected


def execute(classpath, evidence):
    batch = list(cases())
    process = subprocess.run(
        ["java", "-cp", classpath, "MutationLab"],
        input="".join(q + "\n" for _, q, _ in batch),
        text=True, capture_output=True, check=True,
    )
    kills = {}
    with (evidence / "outcomes.csv").open("w", newline="") as output:
        writer = csv.writer(output)
        writer.writerow(["family", "input", "reference", "mutation", "result", "killed"])
        for (family, query, expected), row in zip(batch, process.stdout.splitlines(), strict=True):
            actual, *values = map(int, row.split(","))
            assert actual == expected, (query, actual, expected)
            kills[family, query] = set()
            for (name, _), value in zip(FAMILIES[family], values, strict=True):
                changed = value != expected
                if changed:
                    assert name not in EQUIVALENT
                    kills[family, query].add(name)
                writer.writerow((family, query, expected, name, value, int(changed)))
    print(f"{len(batch)} Java baseline cases match Python; {len(batch)*4} mutant observations")
    return kills


def score(kills, evidence):
    with (evidence / "budgets.csv").open("w", newline="") as output:
        writer = csv.writer(output)
        writer.writerow(["family", "tier", "operations", "seed", "budget", "tests",
                         "killed", "inventory", "proved_equivalent", "killed_names"])
        for family, inventory in FAMILIES.items():
            for tier, operations in (("core", {inventory[0][1]}),
                                     ("extended", {op for _, op in inventory})):
                batch = [q for name, q in kills if name == family and q.split("|")[0] in operations]
                eligible = {name for name, op in inventory if op in operations}
                for seed in DESIGN["seeds"]:
                    reordered = random.Random(seed).sample(batch, len(batch))
                    last = set()
                    for budget in DESIGN["budgets"] + ["all"]:
                        length = len(reordered) if budget == "all" else min(budget, len(reordered))
                        found = set().union(*(kills[family, q] for q in reordered[:length])) & eligible
                        assert last <= found
                        if budget == "all":
                            assert found == eligible - EQUIVALENT
                        last = found
                        writer.writerow((family, tier, len(operations), seed, budget, length,
                                         len(found), len(eligible), len(eligible & EQUIVALENT),
                                         ";".join(sorted(found))))


def exercises(kills):
    assert kills["calendar", "leap|1900"] == {"century"}
    assert kills["calendar", "leap|2000"] == set()
    assert kills["text", "runs|"] == set()
    assert kills["text", "runs|a"] == {"missing-head"}
    assert kills["text", "longest|abbb"] == {"forget-tail"}
    assert kills["text", "count-a|aba"] == {"short-count"}
    assert len(set().union(*kills.values())) == 6
    print("All six non-equivalent mutants have explicit witnesses; two equivalents stayed unchanged")


if __name__ == "__main__":
    result = execute(sys.argv[1], Path(sys.argv[2]))
    exercises(result)
    score(result, Path(sys.argv[2]))
