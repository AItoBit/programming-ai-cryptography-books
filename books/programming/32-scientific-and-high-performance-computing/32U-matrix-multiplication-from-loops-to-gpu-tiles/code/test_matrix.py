import itertools
import random
import unittest

from matrix import blocked, missing_term, reference


class MatrixTests(unittest.TestCase):
    def test_exercise_1_missing_term(self):
        self.assertEqual(missing_term([1, 2, 3], [7, 9, 11], 2), 33)

    def test_exercise_2_rectangular_product(self):
        self.assertEqual(blocked([[1, -2], [0, 3]], [[4, 1, 0], [2, -1, 5]], 8),
                         [[0, 3, -10], [6, -3, 15]])

    def test_exercise_3_compare_shapes_and_tiles(self):
        rng = random.Random(32)
        for m, k, n in itertools.product(range(1, 6), repeat=3):
            a = [[rng.randrange(-7, 8) for _ in range(k)] for _ in range(m)]
            b = [[rng.randrange(-7, 8) for _ in range(n)] for _ in range(k)]
            for tile in (1, 2, 3, 8):
                with self.subTest(shape=(m, k, n), tile=tile):
                    self.assertEqual(blocked(a, b, tile), reference(a, b))

    def test_invalid_shapes_and_width(self):
        for args in [([], [[1]], 1), ([[1, 2]], [[3]], 1),
                     ([[1], [2, 3]], [[4]], 1), ([[1]], [[2]], 0)]:
            with self.subTest(args=args), self.assertRaises(ValueError):
                blocked(*args)
