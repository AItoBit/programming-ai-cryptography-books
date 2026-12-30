"""Render the predeclared holdout comparison from the archived summary."""
import argparse
import csv
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def plot(summary, output):
    with summary.open(encoding="utf-8") as f:
        table = [{k: float(v) for k, v in r.items()} for r in csv.DictReader(f)]
    common = [r for r in table if r["template"] == -1]
    budgets = [int(r["budget"]) for r in common]
    fig, (left, right) = plt.subplots(1, 2, figsize=(9.2, 3.4), layout="constrained")
    for key, color, marker, title in (
        ("majority_per_1000", "#35536f", "o", "Repeated sampling + vote"),
        ("selector_per_1000", "#006f5a", "s", "Learned selector"),
    ):
        left.plot(budgets, [r[key] for r in common], label=title, color=color, marker=marker)
    left.set(title="All three held-out templates", ylabel="Verified answers / 1,000 tokens",
             xlabel="Token cap per puzzle", xticks=budgets)
    left.legend(frameon=False, fontsize=8)
    shifted = [r for r in table if r["template"] == 8]
    for rows, label, color in ((common, "All templates", "#006f5a"), (shifted, "Inverted cue: T8", "#ab4a2e")):
        delta = [r["delta"] for r in rows]
        low = [d - r["lower"] for d,r in zip(delta, rows)]
        high = [r["upper"] - d for d,r in zip(delta, rows)]
        right.errorbar(budgets, delta, yerr=(low, high), label=label, color=color,
                       marker="o", capsize=3)
    right.axhline(0, color="#64717b", lw=0.8)
    right.set(title="Selector minus vote", ylabel="Difference / 1,000 tokens",
              xlabel="Token cap per puzzle", xticks=budgets)
    right.legend(frameon=False, fontsize=8)
    for axis in (left, right):
        axis.grid(axis="y", alpha=.2)
        axis.spines[["top", "right"]].set_visible(False)
    fig.savefig(output, dpi=170)
    plt.close(fig)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("summary", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    plot(args.summary, args.output)
