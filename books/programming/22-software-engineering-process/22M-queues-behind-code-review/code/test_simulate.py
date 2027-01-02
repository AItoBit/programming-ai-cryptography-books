import unittest

from simulate import Review, simulate, verify


class QueueTests(unittest.TestCase):
    def test_equal_arrivals_have_file_order(self):
        arrivals = (Review(7, 0, 0, 4, 9), Review(8, 0, 0, 4, 9), Review(9, 1, 1, 4, 9))
        for policy, waits in [("expertise", [0, 4, 0]), ("rotation", [0, 0, 3])]:
            observed = tuple(simulate(arrivals, policy))
            self.assertEqual([event[-1] for event in observed], waits)
            verify(arrivals, observed, policy)

    def test_empty(self):
        self.assertEqual(list(simulate([], "rotation")), [])

    def test_ready_reviewer_waits_until_arrival(self):
        late = tuple(simulate([Review(1, 19, 1, 2, 5)], "expertise"))
        self.assertEqual(late, ((1, 19, 1, 1, 19, 21, 2, 0),))

    def test_invalid(self):
        bad = (
            (Review(1, -1, 0, 1, 2),),
            (Review(1, 0, 1, 0, 3),),
            (Review(1, 0, 2, 1, 3),),
            (Review(1, 0, 1, 4, 3),),
            (Review(1, 1, 1, 1, 2), Review(2, 0, 1, 1, 2)),
            (Review(1, 1, 1, 1, 2), Review(1, 1, 1, 1, 2)),
        )
        for arrivals in bad:
            with self.subTest(arrivals=arrivals):
                with self.assertRaises(ValueError):
                    list(simulate(arrivals, "expertise"))
        with self.assertRaises(ValueError):
            list(simulate([], "unrecognized"))


if __name__ == "__main__":
    unittest.main()
