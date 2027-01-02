"""One paired rollout ledger, with a fixed release and an adaptive release."""
import csv
import sys
from dataclasses import dataclass

SHARES = (5, 20, 50, 100)
HOURS = 16
SAMPLE = 200
WINDOWS = ("steady", "common_shock", "early_harm", "late_harm", "weak_harm")
HEADER = ("scenario", "seed", "policy", "hour", "share", "requests", "excess_bps",
          "control_errors", "canary_errors", "decision", "impact_units")


@dataclass(frozen=True)
class Gate:
    stage: int = 0
    streak: int = 0
    stopped: bool = False


def advance(gate, delta):
    if gate.stage not in range(4) or gate.streak not in (-1, 0, 1):
        raise ValueError("invalid stage or streak")
    if gate.stopped:
        return gate, "stopped"
    if not -SAMPLE <= delta <= SAMPLE:
        raise ValueError("delta outside the two cohort counts")
    if delta >= 5:
        if gate.streak == -1:
            return Gate(gate.stage, 0, True), "rollback"
        return Gate(gate.stage, -1), "hold"
    if gate.streak == 1 and gate.stage < 3:
        return Gate(gate.stage + 1), "promote"
    return Gate(gate.stage, 1), "observe"


def draw(state):
    return state * 16807 % 2147483647


def workload(scenario, seed):
    if scenario not in WINDOWS or not 1 <= seed <= 60:
        raise ValueError("require known scenario and seed 1..60")
    state = seed
    for hour in range(HOURS):
        state = draw(state)
        demand = 20000 + state % 30001
        common = 100 + (450 if scenario == "common_shock" and 4 <= hour < 8 else 0)
        excess = {
            "early_harm": 550,
            "late_harm": 550 if hour >= 6 else 0,
            "weak_harm": 120,
        }.get(scenario, 0)
        control = canary = 0
        for _ in range(SAMPLE):
            state = draw(state)
            control += int(state % 10000 < common)
            state = draw(state)
            canary += int(state % 10000 < common + excess)
        yield demand, excess, control, canary


def simulate(scenario, seed, policy):
    if policy not in ("fixed", "adaptive"):
        raise ValueError("unknown policy")
    gate = Gate()
    for hour, (demand, excess, control, canary) in enumerate(workload(scenario, seed)):
        if policy == "fixed":
            share, decision = SHARES[min(hour // 2, 3)], "scheduled"
        elif gate.stopped:
            share, decision = 0, "stopped"
        else:
            share = SHARES[gate.stage]
            gate, decision = advance(gate, canary - control)
        if share == 0:
            control = canary = -1
        yield (scenario, seed, policy, hour, share, demand, excess, control, canary,
               decision, demand * share * excess)


def main(filename):
    with open(filename, "w", newline="") as file:
        out = csv.writer(file, lineterminator="\n")
        out.writerow(HEADER)
        for scenario in WINDOWS:
            for seed in range(1, 61):
                for policy in ("fixed", "adaptive"):
                    out.writerows(simulate(scenario, seed, policy))


if __name__ == "__main__":
    main(sys.argv[1])
