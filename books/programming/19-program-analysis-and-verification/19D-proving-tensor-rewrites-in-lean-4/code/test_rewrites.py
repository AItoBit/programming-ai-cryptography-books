import itertools
import os
from pathlib import Path
import random
import subprocess
import unittest

from exercises import (carry_with_initial, float_reassociation, repeated_bias_counterexample,
                       short_final_tile)
from rewrites import Domain, Rule, apply_checked, associate_binary32, eligible, tiles

ROOT = Path(__file__).resolve().parents[1]
LEAN_EXE = Path(os.environ.get("REWRITE_CHECK", ROOT / "lean/.lake/build/bin/rewritecheck"))


def lean(*args):
    return subprocess.run([str(LEAN_EXE.resolve()), *map(str, args)], capture_output=True,
                          text=True, check=True, timeout=10).stdout.strip()


class RewriteTests(unittest.TestCase):
    def test_worked_examples(self):
        self.assertEqual(short_final_tile(), ([[3, 8], [-2, 9], [1]], 24))
        self.assertEqual(carry_with_initial(), 16)
        self.assertEqual(repeated_bias_counterexample(), (16, 21, "rejected"))
        self.assertEqual(float_reassociation(), (0, 1, "rejected"))

    def test_tile_boundaries(self):
        for width, length in itertools.product(range(1, 9), range(21)):
            source = list(range(length))
            blocks = tiles(width, source)
            self.assertEqual(list(itertools.chain.from_iterable(blocks)), source)
            self.assertTrue(all(len(block) == width for block in blocks[:-1]))
            if blocks:
                self.assertEqual(len(blocks[-1]), (length - 1) % width + 1)

    def test_native_lean_integer_agreement(self):
        rng = random.Random(19)
        for width, length in itertools.product((1, 2, 3, 8, 64), (0, 1, 3, 7, 8, 9, 32)):
            terms = [rng.randint(-10_000, 10_000) for _ in range(length)]
            bias = rng.randint(-20, 20)
            expected = sum(terms) + bias
            self.assertEqual(apply_checked(Domain.INTEGER, Rule.TILED, width, terms, bias), expected)
            self.assertEqual(lean("tile", width, bias, *terms), str(expected))

    def test_native_lean_guard_agreement(self):
        for domain, rule, width in itertools.product(Domain, Rule, (0, 1, 2)):
            expected = domain is Domain.INTEGER and rule is Rule.TILED and width > 0
            self.assertEqual(eligible(domain, rule, width), expected)
            self.assertEqual(lean("check", domain.value, rule.value, width),
                             "accepted" if expected else "rejected")
        self.assertEqual(lean("tile", 0, 4, 1), "rejected")

    def test_native_lean_binary32_agreement(self):
        for edge, delta in itertools.product((2**24, -2**24), range(-7, 8)):
            args = (edge, delta, -edge)
            expected = associate_binary32(*args)
            self.assertEqual(lean("fp", *args), " ".join(map(str, expected)))
        self.assertEqual(lean("fp", 2**24, 1, -(2**24)), "0 1")
        self.assertEqual(lean("fp", 2**25, 1, 0), "outside model")
        with self.assertRaises(ValueError):
            associate_binary32(2**25, 1, 0)


if __name__ == "__main__":
    unittest.main()
