import csv
from pathlib import Path

book = Path("verso/Book.lean")
source = book.read_text()
with open("data/bias.csv", newline="") as f:
    rows = [{k: (v.replace("_", " ") if k == "scenario" else float(v))
             for k, v in r.items()} for r in csv.DictReader(f)]
paragraphs = [
    "{scenario}: retained fraction {retained:.3f}. Mean bias was {prepost_bias:+.2f} points "
    "for the treated before-and-after estimator, {unmatched_bias:+.2f} for the unmatched "
    "difference of changes, and {matched_bias:+.2f} for matching. The 95 percent percentile "
    "interval for mean matching bias was {low:+.2f} to {high:+.2f} points. "
    "Mean paired absolute baseline distance was {baseline_gap:.2f} points.".format(**row)
    for row in rows
]
assert source.count("RESULTS_PENDING") == 1
book.write_text(source.replace("RESULTS_PENDING", "\n\n".join(paragraphs)))
