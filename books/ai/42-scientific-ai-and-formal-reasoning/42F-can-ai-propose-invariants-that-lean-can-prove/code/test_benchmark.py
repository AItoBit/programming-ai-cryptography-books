"""Reproduce the lab answers and check the independent executable model."""
import csv
from pathlib import Path
import unittest

from benchmark import Case, SEED, cases, fit, features, pool, rank


class LabSolutions(unittest.TestCase):
    def test_lab1_accumulator_and_negative_input(self):
        c = Case("manual", "demo", 2, 1, -3, 0, 0, 4, "x", 0)
        self.assertEqual(list(c.states(3)), [(0, 7, 0), (1, 4, 4), (2, 1, 8), (3, -2, 12)])
        self.assertEqual(list(c.states(0)), [(0, 1, 0)])
        self.assertTrue(c.goal(3, list(c.states(3))[-1]))
        with self.assertRaises(ValueError):
            list(c.states(-1))

    def test_lab2_find_failure_modes(self):
        c = Case("manual", "demo", 2, 1, -3, 0, 0, 4, "x", 0)
        vacuous, fitted, offset, drift, *_ = pool(c)
        self.assertTrue(vacuous.holds(3, (3, 0, 12)))
        self.assertFalse(c.goal(3, (3, 0, 12)))
        start, one, *_ = c.states(3)
        self.assertFalse(offset.holds(3, start))
        self.assertTrue(drift.holds(3, start))
        self.assertFalse(drift.holds(3, one))
        self.assertTrue(fitted.holds(3, one))

    def test_lab3_delayed_step_and_broader_grammar(self):
        c = Case("branch", "demo", 0, 0, 1, 0, 0, 0, "x", 1)
        self.assertEqual([s[1] for s in c.states(5)], [0, 1, 2, 4, 6, 8])
        weak = pool(c)[1]
        self.assertTrue(all(weak.holds(2, s) for s in c.states(2)))
        self.assertFalse(weak.holds(3, list(c.states(3))[-1]))
        for n in range(31):
            for i, x, _ in c.states(n):
                self.assertEqual(x, i + max(0, i - 2))

    def test_frozen_partition_and_numerical_reference(self):
        fixtures = cases()
        self.assertEqual(len(fixtures), 26)
        self.assertEqual(sum(c.family == "train" for c in fixtures), 8)
        self.assertEqual(len({(c.ax, c.bx, c.dx, c.ay, c.by, c.dy) for c in fixtures}), 26)
        self.assertEqual(SEED, 42046)
        for c in fixtures:
            self.assertEqual(len(set(pool(c))), 13)
            for n in range(17):
                states = list(c.states(n))
                self.assertEqual([s[0] for s in states], list(range(n+1)))
                self.assertTrue(c.goal(n, states[-1]), (c, n))

    def test_lab4_reconstruct_coverage_from_logged_obligations(self):
        folder = Path(__file__).resolve().parents[1]/"data"
        with (folder/"candidates.csv").open(encoding="utf-8") as stream:
            values = list(csv.DictReader(stream))
        self.assertEqual(len(values), 26*13)
        verdicts = {(r["case"], int(r["candidate"])): int(r["certified"]) for r in values}
        self.assertTrue(all(int(r["certified"]) == int(r["init"])*int(r["step"])*int(r["exit"])
                            for r in values))
        first = [r for r in values if r["case"] == "train_00"]
        self.assertEqual([int(first[2]["init"]), int(first[3]["step"]), int(first[0]["exit"])],
                         [0, 0, 0])
        training = [(features(c, a), verdicts[c.name, i]) for c in cases() if c.family == "train"
                    for i, a in enumerate(pool(c))]
        weights = fit(training)
        with (folder/"placements.csv").open(encoding="utf-8") as stream:
            placements = {r["case"]: r for r in csv.DictReader(stream)}
        for c in cases():
            if c.family == "train":
                continue
            for method, order in rank(c, pool(c), weights).items():
                expected = next((i for i, j in enumerate(order, 1) if verdicts[c.name, j]), 0)
                self.assertEqual(expected, int(placements[c.name][method]))
        delayed = [r for r in placements.values() if r["family"] == "delayed"]
        self.assertTrue(all(r["grammar_ceiling"] == "0" for r in delayed))


if __name__ == "__main__":
    unittest.main()
