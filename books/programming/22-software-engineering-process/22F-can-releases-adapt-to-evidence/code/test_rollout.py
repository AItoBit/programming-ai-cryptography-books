import unittest

from rollout import Gate, advance, simulate, workload


class RolloutTests(unittest.TestCase):
    def test_threshold_and_rollback(self):
        held, decision = advance(Gate(), 5)
        self.assertEqual((held, decision), (Gate(0, -1), "hold"))
        stop, decision = advance(held, 5)
        self.assertEqual((stop, decision), (Gate(0, 0, True), "rollback"))
        self.assertEqual(advance(stop, 0), (stop, "stopped"))

    def test_two_greens_and_upper_bound(self):
        good, decision = advance(Gate(1), 4)
        self.assertEqual((good, decision), (Gate(1, 1), "observe"))
        self.assertEqual(advance(good, 4), (Gate(2), "promote"))
        self.assertEqual(advance(Gate(3, 1), 0), (Gate(3, 1), "observe"))
        self.assertEqual(advance(Gate(0, -1), 0), (Gate(0, 1), "observe"))

    def test_unobserved_after_rollback_and_impact(self):
        rows = list(simulate("early_harm", 1, "adaptive"))
        stopped = next(i for i, row in enumerate(rows) if row[-2] == "rollback")
        self.assertTrue(all(row[4] == 0 and row[7:9] == (-1, -1) and row[-1] == 0
                            for row in rows[stopped + 1:]))
        self.assertEqual(40000 * 5 * 550 // 1000000, 110)

    def test_invalid_inputs(self):
        with self.assertRaises(ValueError):
            advance(Gate(4), 0)
        with self.assertRaises(ValueError):
            advance(Gate(), 201)
        with self.assertRaises(ValueError):
            list(workload("steady", 0))
        with self.assertRaises(ValueError):
            list(workload("unregistered", 1))


if __name__ == "__main__":
    unittest.main()
