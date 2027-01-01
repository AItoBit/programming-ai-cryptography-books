"""Reduce full timing runs to paired ratios within blocks on each toolchain."""
import csv
from collections import defaultdict
from pathlib import Path
import statistics
import sys


def inspect(directory):
    for path in sorted(directory.glob("*.csv")):
        groups = defaultdict(dict)
        with path.open(newline="") as stream:
            for row in csv.DictReader(stream):
                group = (int(row["size"]), int(row["threshold"]), int(row["block"]))
                assert row["method"] not in groups[group]
                groups[group][row["method"]] = int(row["ns"])
        assert len(groups) == 40
        trials = defaultdict(list)
        for (size, threshold, _), times in groups.items():
            assert set(times) == {"direct", "pipeline", "callback", "fresh", "reuse"}
            trials[size, threshold].append(times)
        for (size, threshold), pairs in sorted(trials.items()):
            assert len(pairs) == 10
            center = {method: statistics.median(block[method] for block in pairs)
                      for method in pairs[0]}
            ratios = [block["fresh"] / block["reuse"] for block in pairs]
            quartiles = statistics.quantiles(ratios, n=4, method="inclusive")
            yield (path.stem, size, threshold, *(f"{center[k]/1000:.3f}" for k in center),
                   f"{statistics.median(ratios):.3f}", f"{quartiles[0]:.3f}", f"{quartiles[2]:.3f}",
                   sum(row["fresh"] > row["callback"] > row["reuse"] for row in pairs),
                   ">".join(sorted(center, key=center.get, reverse=True)))


if __name__ == "__main__":
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("compiler", "size", "threshold", "direct_us", "pipeline_us", "callback_us",
                     "fresh_us", "reuse_us", "fresh_reuse_ratio_p50", "fresh_reuse_ratio_p25",
                     "fresh_reuse_ratio_p75", "blocks_fresh_gt_callback_gt_reuse", "slow_to_fast"))
    writer.writerows(inspect(Path(sys.argv[1])))
