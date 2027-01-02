import csv
from pathlib import Path

root = Path(__file__).resolve().parent.parent
with (root / "evidence/cpu-summary.csv").open() as stream:
    rows = {r["workload"]: r for r in csv.DictReader(stream)}
copy, compute, mixed = (rows[name] for name in ("copy", "compute", "mixed"))
bandwidth = float(copy["logical_bytes"]) / float(copy["median_ns"])
intensity = float(mixed["intensity"])
measured = float(mixed["measured_gflops"])
roof = float(mixed["empirical_roof_gflops"])
gap = roof - measured
if gap >= 0:
    comparison = f"The observed rate was {gap:.3f} GFLOP/s below the empirical roof."
else:
    comparison = f"The observed rate exceeded the empirical roof by {-gap:.3f} GFLOP/s."
paragraph = (
    f"The CPU copy anchor reached {bandwidth:.3f} logical GB/s, and the compute anchor reached "
    f'{float(compute["measured_gflops"]):.3f} GFLOP/s. In the mixed workload the model uses '
    f"{intensity:.3f} FLOP per logical byte. It gives an empirical roof of {roof:.3f} GFLOP/s, "
    f"versus an observed median rate of {measured:.3f} GFLOP/s. "
    + comparison
)
book = root / "verso/Book.lean"
source = book.read_text()
assert source.count("CPU MEASUREMENT PARAGRAPH") == 1
book.write_text(source.replace("CPU MEASUREMENT PARAGRAPH", paragraph))
