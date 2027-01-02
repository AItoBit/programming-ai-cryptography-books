import unittest
from fairshare import distribute

class OffsetTests(unittest.TestCase):
    def test_wrap(self):
        self.assertEqual(distribute(11, 4, 3), [3, 3, 2, 3])
        self.assertEqual(distribute(11, 4, 7), [3, 3, 2, 3])

    def test_exhaustive_small_domain(self):
        for seats in range(1, 12):
            for total in range(40):
                base = distribute(total, seats)
                for offset in range(2 * seats):
                    shifted = distribute(total, seats, offset)
                    expected = [base[(i - offset) % seats] for i in range(seats)]
                    self.assertEqual(shifted, expected)
                    self.assertEqual(sum(shifted), total)

    def test_reject_negative(self):
        with self.assertRaises(ValueError):
            distribute(11, 4, -1)
