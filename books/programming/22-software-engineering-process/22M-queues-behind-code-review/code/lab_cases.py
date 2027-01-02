"""Generate the shared exercise ledger with the production simulator."""
import csv
from pathlib import Path

from simulate import Review, simulate

cases = {
    "tie": (
        Review(7, 0, 0, 4, 9),
        Review(8, 0, 0, 4, 9),
        Review(9, 1, 1, 4, 9),
    ),
    "idle": (Review(1, 19, 1, 2, 5),),
    "alternating": tuple(Review(i, i, i % 2, 2, 7) for i in range(4)),
}
expected_waits = {
    ("tie", "expertise"): [0, 4, 0],
    ("tie", "rotation"): [0, 0, 3],
    ("idle", "expertise"): [0],
    ("alternating", "expertise"): [0, 0, 0, 0],
    ("alternating", "rotation"): [0, 0, 0, 0],
}
with Path("data/exercises.csv").open("w", newline="") as file:
    writer = csv.writer(file)
    writer.writerow(("case_name", "policy", "id", "arrival", "topic", "reviewer",
                     "start", "finish", "service", "wait"))
    for (name, policy), waits in expected_waits.items():
        rows = tuple(simulate(cases[name], policy))
        assert [row[-1] for row in rows] == waits
        writer.writerows((name, policy, *row) for row in rows)
