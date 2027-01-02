from pathlib import Path
import csv
from statistics import median

root = Path(__file__).resolve().parent.parent
with (root / "evidence/replay.csv").open() as stream:
    rows = list(csv.DictReader(stream))
paragraphs = []
for policy in ("fixed", "winners", "failures"):
    group = [row for row in rows if row["policy"] == policy]
    assert len(group) == 4 and all(row["confirmation_ratio"] for row in group)
    attempts = median(int(row["first_near_rank"]) for row in group)
    ratio = median(float(row["confirmation_ratio"]) for row in group)
    paragraphs.append(f"The {policy} policy had median first-near rank {attempts:g} of six "
                      f"candidates and a median confirmation ratio of {ratio:.3f} "
                      "after the three-placement budget, across four held-out tasks.")
book = root / "verso/Book.lean"
source = book.read_text()
assert source.count("MEASUREMENT INSERT") == 1
book.write_text(source.replace("MEASUREMENT INSERT", "\n\n".join(paragraphs)))
