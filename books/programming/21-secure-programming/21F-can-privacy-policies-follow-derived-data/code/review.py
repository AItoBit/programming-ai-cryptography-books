from collections import defaultdict
import csv
from pathlib import Path

root = Path(__file__).resolve().parent.parent

with (root / "evidence/matches.csv").open() as f:
    matches = defaultdict(list)
    for row in csv.DictReader(f):
        matches[row["scenario"], row["key"], row["world"]].append((row["lhs"], row["rhs"]))
with (root / "data/scenarios.csv").open() as f:
    labels = list(csv.DictReader(f))
with (root / "evidence/decisions.csv").open("w") as f:
    writer = csv.writer(f, lineterminator="\n")
    writer.writerow(["scenario", "join_key", "static_public", "paired_equal", "false_block_in_pair"])
    valid = blocked = changed = 0
    for row in labels:
        case = row["scenario"]
        for key in ("public", "private"):
            permitted = key == "public"
            same = matches[case, key, "a"] == matches[case, key, "b"]
            assert same == (permitted or row["private_stable_expected"] == "yes"), (case, key)
            valid += same
            blocked += not permitted and same
            changed += not same
            writer.writerow([case, key, permitted, same, not permitted and same])
    assert (valid, blocked, changed) == (8, 3, 2)
print("Ten requests: eight paired-equal, three of those blocked, two private joins differed.")
