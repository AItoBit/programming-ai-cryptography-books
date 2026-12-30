import csv
from pathlib import Path
import unittest

from contracts import Task
from lower_suite import examples as lower
from upper_suite import examples as upper
from adjudicate import first_witness


class RankBenchmark(unittest.TestCase):
    def test_incomplete_lower(self):
        t = Task(100, 2, -4, 6)
        patched = lambda x: max(-4, 2*x)
        self.assertTrue(all(patched(x) == y for x, y in lower(t)))
        self.assertFalse(all(patched(x) == y for x, y in upper(t)))
        self.assertEqual(first_witness(t, patched), (4, 6, 8))

    def test_complete_repair(self):
        t = Task(100, 2, -4, 6)
        self.assertIsNone(first_witness(t, lambda x: min(6, max(-4, 2*x))))

    def test_recorded_blind_replay(self):
        data = Path(__file__).resolve().parents[1] / "data"
        with (data/"scores.csv").open() as f:
            rows = list(csv.DictReader(f))
        with (data/"blind-decisions.csv").open() as f:
            verdicts = {r["blind"]: r for r in csv.DictReader(f)}
        disputed = {r["blind"] for r in rows if r["suite_a"] != r["suite_b"]}
        self.assertEqual(set(verdicts), disputed)
        self.assertTrue(all(v["checked_pass"] == "0" for v in verdicts.values()))
        self.assertEqual(len({(r["task"],r["agent"]) for r in rows}), 72)
        self.assertEqual({r["attempt_cap"] for r in rows}, {"3"})
