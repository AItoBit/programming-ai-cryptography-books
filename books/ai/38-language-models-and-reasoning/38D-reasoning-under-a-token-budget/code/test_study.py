import unittest
from unittest.mock import patch
from study import Puzzle, SPLITS, BUDGETS, Candidate, candidates, cost, features, majority, prefix, puzzles, train, learned, torch


class StudyTests(unittest.TestCase):
    def test_oracle_and_fault_model(self):
        p = Puzzle(8, 3, 2, 4, 7)
        self.assertEqual(p.oracle(), 3)
        self.assertTrue(all(0 <= c.value < 7 for c in candidates(p, 7)))

    def test_budget_exact_and_abstention(self):
        c = Candidate(1, 0.5, False, "answer 1")
        self.assertEqual(prefix("one two", [c, c], 1), ([], 0))
        self.assertEqual(prefix("one two", [c, c], 2), ([], 2))
        self.assertEqual(prefix("one two", [c, c], 4), ([c], 4))
        self.assertIsNone(majority([]))

    def test_disjoint_templates_and_ties(self):
        self.assertEqual(sum(map(len, SPLITS.values())), len(set.union(*(set(v) for v in SPLITS.values()))))
        c1, c2 = Candidate(2, .2, False, "candidate"), Candidate(1, .1, False, "candidate")
        self.assertEqual(majority([c1, c2]), 2)

    def test_selector_uses_no_verifier_at_inference(self):
        torch.set_num_threads(1)
        model = train(11)
        p = puzzles("test", 1, 709)[0]
        pool, spent = prefix(p.prompt(), candidates(p, 4), BUDGETS[1])
        self.assertLessEqual(spent, BUDGETS[1])
        self.assertEqual(spent, cost(p.prompt()) + sum(cost(c.text) for c in pool))
        self.assertEqual(features(pool).shape, (len(pool), 3))
        with patch.object(Puzzle, "oracle", side_effect=AssertionError("oracle during selection")):
            self.assertIn(learned(pool, model), [c.value for c in pool])


if __name__ == "__main__":
    unittest.main()
