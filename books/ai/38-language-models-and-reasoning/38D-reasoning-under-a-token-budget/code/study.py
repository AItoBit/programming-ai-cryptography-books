"""Paired evaluation of a learned reranker on synthetic arithmetic proposals."""
import argparse
from collections import Counter
import csv
import operator
from dataclasses import dataclass
from pathlib import Path
import random
from statistics import quantiles

import torch
from torch import nn

OPS = ("add", "sub", "mul")
TEMPLATES = [(a, b) for a in OPS for b in OPS]
SPLITS = {"train": (0, 1, 2, 3), "dev": (4, 5), "test": (6, 7, 8)}
BUDGETS = (32, 64, 128, 256)
SEEDS = (11, 29, 47)


def apply(op, a, b):
    if op == "add":
        return a + b
    if op == "sub":
        return a - b
    return a * b


def cost(text):
    return len(text.split())


@dataclass(frozen=True)
class Puzzle:
    tid: int
    a: int
    b: int
    c: int
    m: int

    def prompt(self):
        first, second = TEMPLATES[self.tid]
        return f"compute {second} ( {first} {self.a} {self.b} ) {self.c} mod {self.m}"

    def oracle(self):
        first, second = TEMPLATES[self.tid]
        operations = {"add": operator.add, "sub": operator.sub, "mul": operator.mul}
        inner = operations[first](self.a % self.m, self.b % self.m) % self.m
        return operations[second](inner, self.c % self.m) % self.m


@dataclass(frozen=True)
class Candidate:
    value: int
    signal: float
    slow: bool
    text: str


def puzzles(split, per_template, seed):
    rng = random.Random(seed)
    return [Puzzle(tid, *(rng.randint(2, 12) for _ in range(3)), rng.choice((5, 7, 11)))
            for tid in SPLITS[split] for _ in range(per_template)]


def candidates(puzzle, seed, count=24):
    rng = random.Random(seed)
    first, second = TEMPLATES[puzzle.tid]
    for _ in range(count):
        slow = rng.random() < 0.5
        signal = rng.random()
        # Template 8 deliberately inverts the reliability signal.
        reliability = (1 - signal) if puzzle.tid == 8 else signal
        chance = 0.10 + 0.65 * reliability + 0.12 * slow
        mid = apply(first, puzzle.a, puzzle.b)
        result = apply(second, mid, puzzle.c)
        if rng.random() >= chance:
            result += rng.randrange(1, puzzle.m)
        value = result % puzzle.m
        trace = f"mode {'slow' if slow else 'fast'} signal {signal:.5f} carry {mid} produced {result} residue {value}"
        if slow:
            trace += " using a second arithmetic pass"
        yield Candidate(value, signal, slow, trace)


def prefix(prompt, proposals, budget):
    spent = cost(prompt)
    if spent > budget:
        return [], 0
    complete = []
    for candidate in proposals:
        size = cost(candidate.text)
        if spent + size > budget:
            break
        complete.append(candidate)
        spent += size
    return complete, spent


def features(pool):
    counts = Counter(c.value for c in pool)
    return torch.tensor([[c.signal, float(c.slow), counts[c.value] / len(pool)]
                         for c in pool], dtype=torch.float32)


def majority(pool):
    if not pool:
        return None
    counts = Counter(c.value for c in pool)
    return max(pool, key=lambda c: counts[c.value]).value


def learned(pool, model):
    if not pool:
        return None
    with torch.inference_mode():
        return pool[int(model(features(pool)).flatten().argmax())].value


def train(seed):
    torch.manual_seed(seed)
    model = nn.Sequential(nn.Linear(3, 8), nn.Tanh(), nn.Linear(8, 1))
    xs, ys = [], []
    for i, p in enumerate(puzzles("train", 75, 301)):
        generated = list(candidates(p, 4000 + i))
        for budget in BUDGETS:
            pool, _ = prefix(p.prompt(), generated, budget)
            if pool:
                xs.append(features(pool))
                ys.extend(float(c.value == p.oracle()) for c in pool)
    x, y = torch.cat(xs), torch.tensor(ys, dtype=torch.float32)
    opt = torch.optim.Adam(model.parameters(), lr=0.035)
    for _ in range(60):
        opt.zero_grad()
        loss = nn.functional.binary_cross_entropy_with_logits(model(x).flatten(), y)
        loss.backward()
        opt.step()
    return model.eval()


def run():
    rows = []
    for seed in SEEDS:
        model = train(seed)
        for split, n, problem_seed, proposal_seed in (("dev", 60, 503, 8000), ("test", 90, 709, 10000)):
            for i, p in enumerate(puzzles(split, n, problem_seed)):
                generated = list(candidates(p, proposal_seed + i))
                for budget in BUDGETS:
                    pool, spent = prefix(p.prompt(), generated, budget)
                    target = p.oracle()
                    rows.append((split, seed, i, p.tid, budget, spent, len(pool),
                                 int(majority(pool) == target), int(learned(pool, model) == target)))
    return rows


def summarize(rows):
    # Use the same puzzle rows for paired differences; keep the three template IDs visible.
    for budgets in BUDGETS:
        for domain in (-1, 6, 7, 8):
            group = [r for r in rows if r[0] == "test" and r[4] == budgets and
                     (domain == -1 or r[3] == domain)]
            total = sum(r[5] for r in group)
            a = sum(r[7] for r in group)
            b = sum(r[8] for r in group)
            bootstrap = []
            rng = random.Random(312 + budgets + domain)
            # Resample puzzle IDs, not individual rows for each training seed.
            by_id = {}
            for r in group:
                by_id.setdefault(r[2], []).append(r)
            by_template = {}
            for runs in by_id.values():
                cell = (sum(r[8] - r[7] for r in runs), sum(r[5] for r in runs))
                by_template.setdefault(runs[0][3], []).append(cell)
            for _ in range(499):
                sample = [x for cells in by_template.values() for x in rng.choices(cells, k=len(cells))]
                bootstrap.append(1000 * sum(x[0] for x in sample) / sum(x[1] for x in sample))
            cuts = quantiles(bootstrap, n=40, method="inclusive")
            yield (budgets, domain, len(group), total, a, b, 1000*a/total, 1000*b/total,
                   1000*(b-a)/total, cuts[0], cuts[-1])


def write(path, header, rows):
    with path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(header.split(","))
        writer.writerows(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    torch.set_num_threads(1)
    torch.use_deterministic_algorithms(True)
    args.directory.mkdir(parents=True, exist_ok=True)
    rows = run()
    write(args.directory/"observations.csv",
          "split,train_seed,puzzle,template,budget,tokens,candidates,majority_correct,selector_correct", rows)
    write(args.directory/"summary.csv",
          "budget,template,rows,tokens,majority_correct,selector_correct,majority_per_1000,selector_per_1000,delta,lower,upper",
          summarize(rows))
    print(f"PyTorch {torch.__version__}; {len(rows)} paired observations; {len(SPLITS['test'])} unseen templates")


if __name__ == "__main__":
    main()
