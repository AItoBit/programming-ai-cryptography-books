from pathlib import Path
import csv

root = Path(__file__).resolve().parent.parent
with (root / "evidence/summary.csv").open() as stream:
    rows = list(csv.DictReader(stream))
paragraphs = []
for shape in (("16", "16"), ("1024", "1024"), ("1024", "1025"), ("4096", "4096")):
    samples = [r for r in rows if (r["rows"], r["cols"]) == shape]
    assert len(samples) == 3
    metrics = [f'{s["method"]} {int(s["median_ns"]) / 1e3:.3f} µs '
               f'(range {int(s["min_ns"]) / 1e3:.3f}–{int(s["max_ns"]) / 1e3:.3f} µs)'
               for s in samples]
    paragraphs.append(f'For {shape[0]} by {shape[1]}, the median and observed range were '
                      + ", ".join(metrics) + ".")
book = root / "verso/Book.lean"
source = book.read_text()
assert source.count("OBSERVATIONS") == 1
book.write_text(source.replace("OBSERVATIONS", "\n\n".join(paragraphs)))
