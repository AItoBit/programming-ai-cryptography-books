#!/usr/bin/env python3
"""Train proposal rankers; only Lean's compiled certificate grants coverage."""
import argparse
import csv
from dataclasses import asdict, dataclass
import hashlib
import json
from math import exp
import os
from pathlib import Path
from random import Random
import re
import subprocess
from tempfile import TemporaryDirectory


PROJECT = Path(__file__).resolve().parents[1]
SEED = 42046
BUDGETS = (1, 3, 6)
PROJECTIONS = {"x": (1, 0), "y": (0, 1), "sum": (1, 1), "diff": (1, -1)}
STAGES = ("init", "step", "exit")
PREAMBLE = "import LoopProof\nopen Invariant42\nset_option warningAsError true\n"


@dataclass(frozen=True)
class Case:
    name: str
    family: str
    ax: int
    bx: int
    dx: int
    ay: int
    by: int
    dy: int
    projection: str
    extra: int

    def states(self, n):
        if type(n) is not int or n < 0:
            raise ValueError("expected a nonnegative integer")
        x, y = self.ax*n + self.bx, self.ay*n + self.by
        yield 0, x, y
        for i in range(n):
            x += self.dx + (self.extra if i >= 2 else 0)
            y += self.dy
            yield i + 1, x, y

    def goal(self, n, state):
        qx, qy = PROJECTIONS[self.projection]
        expected = (qx*(self.ax + self.dx) + qy*(self.ay + self.dy))*n
        expected += qx*self.bx + qy*self.by + qx*self.extra*max(0, n - 2)
        return project(self.projection, state) == expected


@dataclass(frozen=True)
class Candidate:
    projection: str
    input_coeff: int
    drift: int
    constant: int

    def holds(self, n, state):
        if self.projection == "any":
            return True
        return project(self.projection, state) == (
            self.input_coeff*n + self.drift*state[0] + self.constant
        )


def project(projection, state):
    qx, qy = PROJECTIONS[projection]
    return qx*state[1] + qy*state[2]


def cases():
    rng = Random(SEED)
    groups = (
        ("train", ("x", "y") * 4),
        ("affine", ("x", "y") * 3),
        ("combined", ("sum", "diff") * 3),
        ("delayed", ("x", "sum", "diff") * 2),
    )
    used = set()
    out = []
    for family, projections in groups:
        for position, projection in enumerate(projections):
            coefficients = tuple(rng.randint(-5, 5) for _ in range(6))
            while (coefficients in used or
                   coefficients[2] == 0 or coefficients[5] == 0):
                coefficients = tuple(rng.randint(-5, 5) for _ in range(6))
            used.add(coefficients)
            extra = (-1 if position % 2 else 1)*rng.randint(1, 3) if family == "delayed" else 0
            out.append(Case(f"{family}_{position:02}", family, *coefficients, projection, extra))
    return out


def pool(case):
    zero = next(case.states(0))
    one = list(case.states(1))
    candidates = [Candidate("any", 0, 0, 0)]
    for term in PROJECTIONS:
        b = project(term, zero)
        a = project(term, one[0]) - b
        d = project(term, one[1]) - project(term, one[0])
        candidates.extend([
            Candidate(term, a, d, b),
            Candidate(term, a, d, b + 1),
            Candidate(term, a, d + 1, b),
        ])
    return candidates


def features(case, cand):
    samples = [(n, s) for n in (0, 1, 2) for s in case.states(n)]
    return (
        1.0,
        sum(cand.holds(n, s) for n, s in samples)/len(samples),
        float(cand.projection == case.projection),
        float(cand.projection == "any"),
    )


def fit(rows):
    """Deterministic full-batch logistic regression with L2 shrinkage."""
    w = [0.0]*len(rows[0][0])
    for _ in range(500):
        gradient = [0.0]*len(w)
        for f, y in rows:
            z = sum(v*x for v, x in zip(w, f))
            residual = 1/(1+exp(-z)) - y
            for j, x in enumerate(f):
                gradient[j] += residual*x
        w = [v - 0.7*(g/len(rows) + (0.005*v if j else 0))
             for j, (g, v) in enumerate(zip(gradient, w))]
    return w


def projection_lean(k):
    return {"x": "s.x", "y": "s.y", "sum": "(s.x + s.y)", "diff": "(s.x - s.y)"}[k]


def case_definition(case):
    a = case
    qx, qy = PROJECTIONS[a.projection]
    target = (a.ax+a.dx)*qx + (a.ay+a.dy)*qy
    offset = a.bx*qx+a.by*qy
    phase = f" + ({a.extra} : Int) * (if 2 ≤ s.i then 1 else 0)" if a.extra else ""
    tail = f" + ({qx*a.extra} : Int) * delayed n" if a.extra else ""
    return f"""def problem_{a.name} : Problem where
  initial := fun n => ⟨0, ({a.ax} : Int) * n + ({a.bx}), ({a.ay} : Int) * n + ({a.by})⟩
  advance := fun s => ⟨s.i + 1, s.x + ({a.dx}){phase}, s.y + ({a.dy})⟩
  goal := fun n s => {projection_lean(a.projection)} = ({target} : Int) * n + ({offset}){tail}
"""


def candidate_definition(case, j, candidate):
    p = f"problem_{case.name}"
    name = f"c_{case.name}_{j:02}"
    c = candidate
    rhs = f"({c.input_coeff} : Int) * n + ({c.drift} : Int) * s.i + ({c.constant})"
    spec = "fun _ _ => True" if c.projection == "any" else f"fun n s => {projection_lean(c.projection)} = {rhs}"
    init = f"  intro n hn\n  simp [{p}, {name}] <;> omega\n"
    step = f"  intro n s hlo hhi h\n  simp [{p}, {name}] at * <;> "
    step += "(by_cases hphase : 2 ≤ s.i <;> simp [hphase] at * <;> omega)\n" if case.extra else "omega\n"
    exit_proof = f"  intro n s hnonneg hexit h\n  simp [{p}, {name}, delayed] at * <;> "
    exit_proof += "(by_cases hphase : n < 2 <;> simp [hphase] at * <;> omega)\n" if case.extra else "omega\n"
    theorems = {
        role: f"theorem {name}_{role} : {kind} {p} {name} := by\n" + proof
        for role, kind, proof in zip(STAGES, ("Initialization", "Preservation", "Exit"),
                                     (init, step, exit_proof))
    }
    return name, f"def {name} : Int → State → Prop := {spec}\n", theorems


def lean_run(command, file, work):
    env = {**os.environ, "LEAN_PATH": str(work), "LEAN_NUM_THREADS": "1"}
    return subprocess.run([command, "--json", str(file)], cwd=work, env=env,
                          text=True, capture_output=True, timeout=150)


def check_case(command, work, case, proposals):
    source = (PREAMBLE + case_definition(case)).splitlines()
    locations = {}
    declarations = []
    for j, proposal in enumerate(proposals):
        name, definition, proofs = candidate_definition(case, j, proposal)
        declarations.append((name, definition, proofs))
        source += definition.splitlines()
        for stage, block in proofs.items():
            start = len(source) + 1
            source += block.splitlines()
            for i in range(start, len(source) + 1):
                locations[i] = (j, stage)
    file = work/"Trial.lean"
    file.write_text("\n".join(source)+"\n", encoding="utf-8")
    attempt = lean_run(command, file, work)
    errors = set()
    if attempt.stderr:
        raise RuntimeError(attempt.stderr)
    for line in attempt.stdout.splitlines():
        item = json.loads(line)
        if item["severity"] != "error":
            continue
        result = locations.get(item["pos"]["line"])
        if result is None or "omega could not prove the goal" not in item["data"]:
            raise RuntimeError(f"unexpected Lean diagnostic for {case.name}: {item}")
        errors.add(result)
    if bool(attempt.returncode) != bool(errors):
        raise RuntimeError(f"inconsistent Lean diagnostics for {case.name}")
    flags = [tuple((j, stage) not in errors for stage in STAGES) for j in range(len(proposals))]
    kept = [case_definition(case)]
    for (name, definition, proofs), status in zip(declarations, flags):
        if not all(status):
            continue
        theorem = "proof_" + name
        p = f"problem_{case.name}"
        kept.extend([
            definition, *proofs.values(),
            f"theorem {name}_certificate : Certificate {p} {name} :=\n"
            f"  ⟨{name}_init, {name}_step, {name}_exit⟩\n",
            f"theorem {theorem} (n : Nat) : {p}.goal n (atHead {p}.advance n ({p}.initial n)) :=\n"
            f"  certifiedExit {p} {name} {name}_certificate n (by rfl) (by intro s; rfl)\n"
            f"#print axioms {theorem}\n",
        ])
    return flags, kept


def correspondence(case):
    """Generate finite reduction checks against the independently run Python loop."""
    p = f"problem_{case.name}"
    checks = []
    for n in (0, 1, 2, 3, 5, 8):
        i, x, y = list(case.states(n))[-1]
        checks.append(
            f"example : atHead {p}.advance {n} ({p}.initial {n}) = "
            f"⟨{i}, ({x}), ({y})⟩ := by decide\n"
        )
    return "".join(checks)


def rank(case, proposals, w):
    def score(c):
        f = features(case, c)
        return sum(a*b for a, b in zip(f, w))
    ids = list(range(len(proposals)))
    random_ids = ids.copy()
    Random(f"{SEED}/{case.name}").shuffle(random_ids)
    def structural_key(i):
        f = features(case, proposals[i])
        return -f[2], -f[1]

    return {
        "seeded_shuffle": random_ids,
        "trace_only": sorted(ids, key=lambda i: -features(case, proposals[i])[1]),
        "goal_then_trace": sorted(ids, key=structural_key),
        "learned": sorted(ids, key=lambda i: -score(proposals[i])),
    }


def write_csv(path, rows):
    with path.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def campaign(command, output, certificate):
    fixture = cases()
    records = []
    kept = [PREAMBLE]
    with TemporaryDirectory(prefix="inv42-") as directory:
        work = Path(directory)
        model = work/"LoopProof.lean"
        model.write_bytes((PROJECT/"lean"/"LoopProof.lean").read_bytes())
        subprocess.run([command, "-o", "LoopProof.olean", "LoopProof.lean"], cwd=work,
                       check=True, capture_output=True, timeout=90)
        for case in fixture:
            proposals = pool(case)
            flags, code = check_case(command, work, case, proposals)
            records.append((case, proposals, flags))
            kept.extend(code)
            kept.append(correspondence(case))
        built = work/"Certificates.lean"
        built.write_text("\n".join(kept), encoding="utf-8")
        verdict = lean_run(command, built, work)
        if verdict.returncode or verdict.stderr:
            raise RuntimeError(verdict.stdout + verdict.stderr)
        axioms = []
        for line in verdict.stdout.splitlines():
            item = json.loads(line)
            if item["severity"] != "information":
                raise RuntimeError(item)
            used = re.search(r"depends on axioms: \[(.*?)\]", item["data"])
            if used and set(used[1].split(", ")) - {"propext", "Quot.sound", "Classical.choice"}:
                raise RuntimeError(f"unexpected axioms: {item}")
            axioms.append(item["data"])
        expected = sum(sum(all(x) for x in flags) for _, _, flags in records)
        if len(axioms) != expected:
            raise RuntimeError(f"missing certificate audits: {len(axioms)} of {expected}")
        certificate.write_bytes(built.read_bytes())
    train = [(features(case, c), int(all(f))) for case, cs, fs in records
             if case.family == "train" for c, f in zip(cs, fs)]
    weights = fit(train)
    output.mkdir(parents=True, exist_ok=True)
    write_csv(output/"cases.csv", [asdict(a) for a in fixture])
    candidates = []
    placements = []
    for case, cs, fs in records:
        for j, (c, f) in enumerate(zip(cs, fs)):
            candidates.append(dict(case=case.name, candidate=j, **asdict(c),
                                   **dict(zip(STAGES, map(int, f))), certified=int(all(f))))
        if case.family == "train":
            continue
        rankings = rank(case, cs, weights)
        first = {method: next((k for k, j in enumerate(order, 1) if all(fs[j])), 0)
                 for method, order in rankings.items()}
        placements.append(dict(case=case.name, family=case.family,
                               grammar_ceiling=int(any(all(x) for x in fs)), **first))
    write_csv(output/"candidates.csv", candidates)
    write_csv(output/"placements.csv", placements)
    summary = []
    for family in ("affine", "combined", "delayed", "all"):
        rows = [r for r in placements if family in (r["family"], "all")]
        for budget in BUDGETS:
            for method in rankings:
                covered = sum(0 < r[method] <= budget for r in rows)
                summary.append(dict(family=family, budget=budget, method=method,
                                    covered=covered, total=len(rows)))
    write_csv(output/"coverage.csv", summary)
    (output/"certificate-audit.txt").write_text("\n".join(axioms)+"\n", encoding="utf-8")
    metadata = {
        "seed": SEED, "training_candidates": len(train),
        "training_positives": sum(y for _, y in train), "weights": weights,
        "certificate_sha256": hashlib.sha256(certificate.read_bytes()).hexdigest(),
    }
    (output/"model.json").write_text(json.dumps(metadata, indent=2)+"\n", encoding="utf-8")
    print(f"{len(placements)} held-out loops, {len(candidates)} proposals, {len(axioms)} audited certificates")


if __name__ == "__main__":
    arg = argparse.ArgumentParser(description=__doc__)
    arg.add_argument("--lean", default="lean")
    arg.add_argument("--out", type=Path, default=PROJECT/"data")
    arg.add_argument("--certificate", type=Path, default=PROJECT/"lean"/"Certificates.lean")
    opt = arg.parse_args()
    campaign(opt.lean, opt.out, opt.certificate)
