"""Construct traces and exact paired interventions for a known Boolean graph."""
from dataclasses import dataclass, replace
import csv
from itertools import product
import json
from pathlib import Path
import random
import sys


@dataclass(frozen=True)
class Episode:
    shared: bool
    local: bool
    noise: bool


def evaluate(e, force_warning=None, force_busy=None):
    warning = e.shared or e.noise if force_warning is None else force_warning
    busy = e.shared or e.local if force_busy is None else force_busy
    return warning, busy, busy


def chain_control(shared, force_warning=None):
    warning = shared if force_warning is None else force_warning
    return warning, warning, warning


def events_of(state, rng, bounds):
    events = [(base + rng.randint(*bounds), name)
              for flag, (base, name) in zip(state, [(400, "warning"), (300, "busy"), (500, "failure")], strict=True)
              if flag]
    return sorted(events)


def latest_candidate(events):
    failures = [t for t, name in events if name == "failure"]
    if not failures:
        return "none"
    return max((t, n) for t, n in events if t < failures[0])[1]


def intervention_flags(e):
    return {
        "warning_clears": not evaluate(e, force_warning=False)[2],
        "busy_clears": not evaluate(e, force_busy=False)[2],
        "shared_clears": not evaluate(replace(e, shared=False))[2],
        "local_clears": not evaluate(replace(e, local=False))[2],
        "both_inputs_clear": not evaluate(replace(e, shared=False, local=False))[2],
    }


def exercises():
    shared_only = Episode(True, False, False)
    shared_and_local = Episode(True, True, False)
    assert evaluate(shared_only) == chain_control(True)
    assert evaluate(Episode(False, False, False)) == chain_control(False)
    assert evaluate(shared_only, force_warning=False) == (False, True, True)
    assert chain_control(True, force_warning=False) == (False, False, False)
    assert intervention_flags(shared_only) == {
        "warning_clears": False, "busy_clears": True,
        "shared_clears": True, "local_clears": False, "both_inputs_clear": True,
    }
    assert not intervention_flags(shared_and_local)["shared_clears"]
    assert intervention_flags(shared_and_local)["both_inputs_clear"]
    assert latest_candidate([(300, "busy"), (400, "warning"), (500, "failure")]) == "warning"
    assert latest_candidate([(300, "busy")]) == "none"
    print("Four worked causal and trace witnesses passed")


def simulate(design, root):
    rnd = random.Random(design["seed"])
    fields = list(intervention_flags(Episode(False, False, False)))
    with (root / "episodes.csv").open("w", newline="") as file, \
         (root / "events.csv").open("w", newline="") as trace:
        w = csv.writer(file)
        t = csv.writer(trace)
        w.writerow(["episode", "shared", "local", "noise", "failure", "latest", "diagnosed", *fields])
        t.writerow(["episode", "tick", "event"])
        for i, flags in enumerate(product([False, True], repeat=3)):
            e = Episode(*flags)
            for j in range(design["jitter_repetitions"]):
                key = f"{i}-{j}"
                state = evaluate(e)
                events = events_of(state, rnd, design["clock_tick_bounds"])
                t.writerows((key, tick, name) for tick, name in events)
                probes = intervention_flags(e)
                intervention = "none"
                if state[2]:
                    candidates = [name for name in ("warning", "busy") if probes[name + "_clears"]]
                    assert candidates == ["busy"]
                    intervention, = candidates
                w.writerow([key, *map(int, flags), int(state[2]), latest_candidate(events),
                            intervention, *map(int, probes.values())])


if __name__ == "__main__":
    exercises()
    simulate(json.loads(Path(sys.argv[1]).read_text()), Path(sys.argv[2]))
