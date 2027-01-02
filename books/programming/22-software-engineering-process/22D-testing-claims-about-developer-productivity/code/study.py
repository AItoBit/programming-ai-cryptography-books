"""Finite synthetic project panels and three effect estimators."""
import csv
import sys
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class Project:
    id: int
    tier: int
    treated: int
    pre: int
    post: int
    untreated_post: int

    @property
    def change(self):
        return self.post - self.pre

    @property
    def effect(self):
        return self.post - self.untreated_post


def draws(seed):
    state = seed
    while True:
        state = (16807 * state) % 2147483647
        yield state


def panel(scenario, seed):
    if scenario not in ("observed", "hidden", "no_overlap") or seed < 1:
        raise ValueError("unknown scenario or invalid seed")
    random = draws(seed)
    for tier, quota in enumerate((2, 4, 6, 8)):
        rows = []
        for offset in range(16):
            priority = next(random)
            baseline = 96 + 14 * tier + next(random) % 19
            trend = 3 + 5 * tier + next(random) % 7 - 3
            hidden = offset % 2
            rows.append((offset, priority, baseline, trend, hidden))
        if scenario == "no_overlap" and tier == 3:
            quota = 16
        ranked = sorted(rows, key=lambda row: (-(row[4] if scenario == "hidden" else 0), row[1], row[0]))
        selected = {row[0] for row in ranked[:quota]}
        for offset, _, pre, trend, hidden in rows:
            treated = int(offset in selected)
            untreated = pre + trend + (12 * hidden if scenario == "hidden" else 0)
            yield Project(tier * 16 + offset, tier, treated, pre, untreated + 8 * treated, untreated)


def estimate(projects):
    if len({p.id for p in projects}) != len(projects):
        raise ValueError("project identifiers must be unique")
    if any(p.treated not in (0, 1) or p.tier not in range(4) for p in projects):
        raise ValueError("invalid assignment or tier")
    treated = sorted((p for p in projects if p.treated), key=lambda p: p.id)
    controls = [p for p in projects if not p.treated]
    if not treated or not controls:
        raise ValueError("require treated and control projects")
    available = {tier: [p for p in controls if p.tier == tier] for tier in range(4)}
    pairs = []
    for project in treated:
        candidates = available[project.tier]
        if candidates:
            best = min(candidates, key=lambda p: (abs(p.pre - project.pre), p.id))
            candidates.remove(best)
            pairs.append((project, best))
    return (
        len(treated), len(controls), sum(p.change for p in treated), sum(p.change for p in controls),
        sum(p.effect for p in treated), len(pairs), sum(t.change - c.change for t, c in pairs),
        sum(t.effect for t, _ in pairs), sum(abs(t.pre - c.pre) for t, c in pairs),
    ), pairs


SUMMARY = (
    "scenario", "seed", "treated", "controls", "treated_change", "control_change",
    "all_effect", "matched", "pair_delta", "matched_effect", "baseline_distance",
)


def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    with (folder / "panels.csv").open("w", newline="") as panels, (
        folder / "python-summary.csv"
    ).open("w", newline="") as summary, (folder / "pairs.csv").open("w", newline="") as pair_file:
        data, results, audit = map(csv.writer, (panels, summary, pair_file))
        data.writerow(("scenario", "seed", *Project.__dataclass_fields__))
        results.writerow(SUMMARY)
        audit.writerow(("scenario", "seed", "treatment_id", "control_id", "tier", "baseline_distance"))
        for scenario in ("observed", "hidden", "no_overlap"):
            for seed in range(1, 41):
                projects = list(panel(scenario, seed))
                counts, pairs = estimate(projects)
                assert counts[5] == (12 if scenario == "no_overlap" else 20)
                assert len({control.id for _, control in pairs}) == len(pairs)
                assert all(t.tier == c.tier for t, c in pairs)
                audit.writerows((scenario, seed, t.id, c.id, t.tier, abs(t.pre - c.pre)) for t, c in pairs)
                data.writerows((scenario, seed, *vars(p).values()) for p in projects)
                results.writerow((scenario, seed, *counts))
    print("Python sealed 7,680 projects across 120 simulated panels.")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
