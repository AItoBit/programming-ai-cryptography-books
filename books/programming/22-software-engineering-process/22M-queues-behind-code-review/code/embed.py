import csv
from pathlib import Path

path = Path("verso/Book.lean")
text = path.read_text()
with open("data/paired.csv", newline="") as file:
    rows = [{key: (float(value) if key != "scenario" else value) for key, value in row.items()} for row in csv.DictReader(file)]
paragraphs = [
    "{scenario}: mean wait {rotation_mean:.2f} minutes on rotation and {expertise_mean:.2f} "
    "on expertise. The paired change was {mean_delta:+.2f} minutes with a 95 percent "
    "percentile interval from {low:.2f} to {high:.2f}. The pooled 90th percentiles were "
    "{rotation_p90:.2f} and {expertise_p90:.2f} minutes, respectively. The mean absolute "
    "review-count gaps were {rotation_review_gap:.1f} and {expertise_review_gap:.1f}, "
    "the busy-minute gaps were {rotation_busy_gap:.1f} and {expertise_busy_gap:.1f}."
      .format(**row) for row in rows
]
assert text.count("RESULTS_PENDING") == 1
path.write_text(text.replace("RESULTS_PENDING", "\n\n".join(paragraphs)))
