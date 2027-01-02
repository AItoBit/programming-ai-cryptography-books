import unittest
from rangeunit import clamp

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
