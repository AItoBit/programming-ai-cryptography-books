import csv
from pathlib import Path

book = Path("verso/Book.lean")
source = book.read_text()
with open("data/summary.csv", newline="") as results:
    rows = [
        {key: (value if key == "project" else float(value)) for key, value in row.items()}
        for row in csv.DictReader(results)
    ]
paragraphs = [
    "{project}: analyzed {n:.0f} intervals and excluded {excluded:.0f}. "
    "The median calendar delay was {calendar:.2f} hours, and the median weekday delay "
    "was {weekday:.2f} hours. Weekend removal changed {changed:.0f} intervals. "
    "The median paired time removed was {median_removed:.2f} hours (bootstrap percentile "
    "interval {low:.2f} to {high:.2f} hours).".format(**row) for row in rows
]
assert source.count("RESULTS_PENDING") == 1
book.write_text(source.replace("RESULTS_PENDING", "\n\n".join(paragraphs)))
