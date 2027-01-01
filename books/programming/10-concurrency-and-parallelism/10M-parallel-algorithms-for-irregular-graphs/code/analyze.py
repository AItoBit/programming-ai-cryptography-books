"""Aggregate workload and elapsed time independently from the raw OpenMP CSV."""
from collections import defaultdict
import csv
from pathlib import Path
import statistics
import sys

runs = defaultdict(list)
with open(sys.argv[1]) as fp:
    for row in csv.DictReader(fp):
        runs[row["graph"],row["policy"],int(row["workers"]),int(row["trial"])].append(row)
assert len(runs) == 40, len(runs)
groups = defaultdict(list)
for (graph,policy,team,rep), rows in runs.items():
    assert [int(r["level"]) for r in rows] == list(range(len(rows)))
    assert len(rows) == (2 if graph=="star" else 95)
    assert int(rows[-1]["discovered"]) == 0
    scanned = []
    for row in rows:
        counts = list(map(int,row["edge_counts"].split("|")))
        assert len(counts) == team
        if policy=="edge":
            assert max(counts)-min(counts) <= 1
        scanned.append(counts)
    edges = sum(map(sum,scanned))
    assert edges == (65536 if graph=="star" else 9024), (graph,edges)
    vertices = sum(int(s["frontier"]) for s in rows)
    assert vertices == (32769 if graph=="star" else 2304)
    assert sum(int(s["discovered"]) for s in rows) == vertices-1
    duration = int(rows[0]["run_ns"])
    assert duration > 0 and all(int(s["run_ns"])==duration for s in rows)
    imbalance = team * sum(map(max,scanned)) / edges
    groups[graph,policy,team].append((duration, imbalance))
with Path(sys.argv[2]).open("w",newline="") as fp:
    writer = csv.writer(fp,lineterminator="\n")
    writer.writerow(["graph","policy","workers","runs","min_ns","median_ns","max_ns",
                     "min_imbalance","median_imbalance","max_imbalance"])
    for key,trials in sorted(groups.items()):
        assert len(trials) == 5
        durations, indexes = zip(*trials)
        imbalance_stats = [f"{fn(indexes):.6f}" for fn in (min, statistics.median, max)]
        writer.writerow([*key,len(trials),min(durations),statistics.median(durations),max(durations),
                         *imbalance_stats])
print(Path(sys.argv[2]).read_text(),end="")
print("40 measured CPU runs verified against graph dimensions and sequential BFS.")
