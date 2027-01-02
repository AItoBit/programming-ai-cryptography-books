import csv
from pathlib import Path

book = Path("verso/Book.lean")
source = book.read_text()
with open("data/summary.csv", newline="") as file:
    rows = list(csv.DictReader(file))

paragraphs = []
for entry in rows:
    name = entry["scenario"].replace("_", " ")
    full = int(entry["full"])
    first_hour = entry["conditional_hour"]
    timing = f"The median first full-exposure hour among those runs was {float(first_hour):g}." if first_hour else (
        "The first full-exposure hour was unobserved in all adaptive runs."
    )
    paragraphs.append(
        f"{name}: the adaptive policy reached full exposure in {full} of 60 runs. "
        f"There were {entry['hold_runs']} runs with a hold and {entry['rollback_runs']} with a rollback. "
        f"{timing} Mean simulated excess events were {float(entry['fixed_impact']):.1f} on the fixed schedule "
        f"and {float(entry['adaptive_impact']):.1f} under the gate. The central empirical range of paired changes "
        f"ran from {float(entry['delta_p05']):.1f} to {float(entry['delta_p95']):.1f} events."
    )
assert source.count("RESULTS_PENDING") == 1
book.write_text(source.replace("RESULTS_PENDING", "\n\n".join(paragraphs)))
