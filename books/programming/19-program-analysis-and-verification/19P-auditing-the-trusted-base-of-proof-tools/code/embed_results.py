"""Insert the measured run in the common Verso manuscript."""
import csv
from pathlib import Path

root = Path(__file__).resolve().parent.parent
book = root / "verso" / "Book.lean"
source = book.read_text()
boundary = "# Exercises"
begin = "## Observed run"
if begin in source:
    prefix, remainder = source.split(begin, 1)
    source = prefix + boundary + remainder.split(boundary, 1)[1]
with (root / "evidence/audit/summary.csv").open() as stream:
    rows = {(r["engine"], r["phase"], r["module"]): r for r in csv.DictReader(stream)}
paragraphs = [begin]
def sample(role, phase, module):
    row = rows[(role, phase, module)]
    return "{median_ms} ms, with a range from {min_ms} to {max_ms} ms".format(**row)
for module in ("Fold", "Compile", "Store"):
    paragraphs.append(
        f"For {module}, the median elapsed Lean source invocation was "
        f"{sample('lean', 'elaboration', module)}. The median Rocq source invocation was "
        f"{sample('rocq', 'elaboration', module)}. The median Rocq object recheck was "
        f"{sample('rocq', 'object-recheck', module)}."
    )
faster = [m for m in ("Fold", "Compile", "Store")
          if float(rows[("rocq", "object-recheck", m)]["median_ms"])
           < float(rows[("rocq", "elaboration", m)]["median_ms"])]
paragraphs.append(
    f"The Rocq object recheck had a strictly smaller median than source compilation for "
    f"{len(faster)} of these three modules. Each median groups seven invocations under the "
    "protocol above. The full series and the runner description accompany the edition."
)
assert source.count(boundary) == 1
book.write_text(source.replace(boundary, "\n\n".join(paragraphs) + "\n\n" + boundary))
