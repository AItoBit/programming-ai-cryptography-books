import csv
from pathlib import Path

book = Path("verso/Book.lean")
text = book.read_text()
with open("data/comparison.csv", newline="") as file:
    rows = list(csv.DictReader(file))

def outcome(value):
    return "included" if value == "1" else "absent"

paragraphs = []
for row in rows:
    values = [outcome(row[k]) for k in ("native_default", "native_enabled", "syft_directory")]
    body = (f'{row["ecosystem"]} candidate {row["name"]}, {row["category"]}. '
            f'Native default {values[0]}, open-feature view {values[1]}, directory scan {values[2]}.')
    if row["python_on_disk"]:
        body += f' Python on-disk metadata {outcome(row["python_on_disk"])}.'
    paragraphs.append(body)
assert text.count("RESULTS_PENDING") == 1
book.write_text(text.replace("RESULTS_PENDING", "\n\n".join(paragraphs)))
