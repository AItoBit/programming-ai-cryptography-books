import unittest

from study import Project, estimate, panel


def fixture():
    return [
        Project(1, 0, 1, 10, 20, 13),
        Project(3, 0, 0, 12, 15, 15),
        Project(2, 0, 0, 8, 11, 11),
        Project(4, 1, 1, 10, 21, 14),
        Project(5, 2, 0, 10, 10, 10),
    ]


class StudyTests(unittest.TestCase):
    def test_tie_and_overlap(self):
        counts, pairs = estimate(fixture())
        self.assertEqual(counts, (2, 3, 21, 6, 14, 1, 7, 7, 2))
        self.assertEqual([(t.id, c.id) for t, c in pairs], [(1, 2)])

    def test_hidden_drift_survives_matching(self):
        rows = [Project(1, 0, 1, 5, 22, 14), Project(2, 0, 0, 5, 8, 8)]
        counts, _ = estimate(rows)
        self.assertEqual(counts[6:8], (14, 8))

    def test_invalid_data(self):
        for rows in ([], fixture()[:1], fixture() + fixture()[:1]):
            with self.assertRaises(ValueError):
                estimate(rows)
        with self.assertRaises(ValueError):
            list(panel("unknown", 1))

    def test_generator_support(self):
        for scenario, matched in [("observed", 20), ("hidden", 20), ("no_overlap", 12)]:
            counts, pairs = estimate(list(panel(scenario, 20)))
            self.assertEqual(counts[5], matched)
            self.assertTrue(all(t.effect == 8 and c.effect == 0 for t, c in pairs))


if __name__ == "__main__":
    unittest.main()
