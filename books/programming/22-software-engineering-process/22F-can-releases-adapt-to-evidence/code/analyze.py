"""Summarize complete paired runs without imputing unreached rollout times."""
from collections import defaultdict
import csv
from pathlib import Path
from statistics import mean, median, quantiles


def main():
    with open("data/rollouts.csv", newline="") as file:
        rows = list(csv.DictReader(file))
    groups = defaultdict(list)
    for row in rows:
        groups[(row["scenario"], int(row["seed"]), row["policy"])].append(row)
    assert len(groups) == 600 and len(rows) == 9600
    results = {}
    for key, trial in groups.items():
        assert [int(row["hour"]) for row in trial] == list(range(16))
        assert all(int(r["impact_units"]) == int(r["requests"]) * int(r["share"]) * int(r["excess_bps"])
                   for r in trial)
        rollback = next((i for i, row in enumerate(trial) if row["decision"] == "rollback"), None)
        if rollback is not None:
            assert all((r["share"], r["control_errors"], r["canary_errors"]) == ("0", "-1", "-1")
                       for r in trial[rollback + 1:])
        results[key] = (
            next((i for i, row in enumerate(trial) if row["share"] == "100"), None),
            sum(row["decision"] == "hold" for row in trial),
            rollback is not None,
            sum(int(row["impact_units"]) for row in trial) / 1000000,
        )
    output = []
    for scenario in dict.fromkeys(row["scenario"] for row in rows):
        pairs = [(results[scenario, seed, "fixed"], results[scenario, seed, "adaptive"])
                 for seed in range(1, 61)]
        assert all(fixed[0] == 6 and not fixed[2] for fixed, _ in pairs)
        adaptive_times = [adaptive[0] for _, adaptive in pairs if adaptive[0] is not None]
        differences = [adaptive[3] - fixed[3] for fixed, adaptive in pairs]
        q = quantiles(differences, n=20, method="inclusive")
        output.append({
            "scenario": scenario, "full": len(adaptive_times), "hold_runs": sum(a[1] > 0 for _, a in pairs),
            "rollback_runs": sum(a[2] for _, a in pairs),
            "conditional_hour": median(adaptive_times) if adaptive_times else "",
            "fixed_impact": mean(f[3] for f, _ in pairs), "adaptive_impact": mean(a[3] for _, a in pairs),
            "delta_p05": q[0], "delta_p95": q[18],
        })
    with Path("data/summary.csv").open("w", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=list(output[0]))
        writer.writeheader()
        writer.writerows(output)
    print(f"Verified {len(rows)} paired hourly rows over {len(groups)} policy runs.")
    for summary in output:
        print(summary)


if __name__ == "__main__":
    main()
