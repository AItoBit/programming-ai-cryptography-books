import unittest
from fairshare import distribute

class DistributionTests(unittest.TestCase):
    def test_conservation_and_spread(self):
        for total in range(80):
            for seats in range(1, 15):
                shares = distribute(total, seats)
                self.assertEqual(len(shares), seats)
                self.assertEqual(sum(shares), total)
                self.assertLessEqual(max(shares) - min(shares), 1)
                self.assertEqual(shares, sorted(shares, reverse=True))

    def test_boundaries(self):
        self.assertEqual(distribute(0, 3), [0, 0, 0])
        self.assertEqual(distribute(2, 4), [1, 1, 0, 0])
        for total, seats in [(-1, 4), (12, 0), (True, 3), (4, 2.5)]:
            with self.assertRaises(ValueError):
                distribute(total, seats)

if __name__ == "__main__":
    unittest.main()
