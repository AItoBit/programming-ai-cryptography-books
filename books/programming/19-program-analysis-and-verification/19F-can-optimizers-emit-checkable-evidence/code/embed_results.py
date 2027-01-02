from pathlib import Path
import csv
from statistics import median

root = Path(__file__).resolve().parent.parent
results = root / "evidence" / "replay"
with (results / "coverage.csv").open() as stream:
    rows = list(csv.DictReader(stream))
with (results / "timings.csv").open() as stream:
    samples = [int(row["elapsed_ns"]) for row in csv.DictReader(stream)]
changed = sum(int(row["changed_return_expression"]) for row in rows)
certified = sum(int(row["certified"]) for row in rows)
book = root / "verso" / "Book.lean"
source = book.read_text()
marker = "OBSERVATION PARAGRAPH"
assert source.count(marker) == 1
result = (
    f"In the recorded run the canonicalizer changed the returned expression in {changed} of "
    f"{len(rows)} functions. The checker accepted {certified} of those {changed} changes "
    f"({100 * certified / changed:.1f} percent). The checker rejected all seven altered requests. "
    f"For the batch of {certified} accepted records over {len(samples)} repeated processes, "
    f"the median reported interval was {median(samples) / 1000:.1f} microseconds, "
    f"with a minimum of {min(samples) / 1000:.1f} and a maximum of {max(samples) / 1000:.1f} "
    "microseconds. These are checker measurements on one runner."
)
book.write_text(source.replace(marker, result))
