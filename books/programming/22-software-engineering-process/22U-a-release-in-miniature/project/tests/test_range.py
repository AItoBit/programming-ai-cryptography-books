import unittest
from rangeunit import clamp, intersection

class ClampTests(unittest.TestCase):
    def test_values(self):
        self.assertEqual(clamp(-4, -2, 3), -2)
        self.assertEqual(clamp(3, -2, 3), 3)
        self.assertEqual(clamp(4, -2, 3), 3)
        self.assertEqual(clamp(0, -2, 3), 0)
        self.assertEqual(clamp(8, 5, 5), 5)

    def test_bad_interval(self):
        with self.assertRaises(ValueError):
            clamp(0, 8, 2)


class IntersectionTests(unittest.TestCase):
    def test_touching(self):
        self.assertEqual(intersection((-2, 3), (3, 9)), (3, 3))

    def test_disjoint(self):
        self.assertIsNone(intersection((-2, 2), (3, 9)))

    def test_reverse(self):
        with self.assertRaises(ValueError):
            intersection((2, 1), (0, 3))

    def test_exhaustive_membership(self):
        from itertools import product
        intervals = [(a, b) for a, b in product(range(-2, 3), repeat=2) if a <= b]
        for a, b in product(intervals, repeat=2):
            result = intersection(a, b)
            for value in range(-3, 4):
                want = a[0] <= value <= a[1] and b[0] <= value <= b[1]
                got = result is not None and result[0] <= value <= result[1]
                self.assertEqual(got, want, (a, b, value))
