"""Compare an independent scalar high-precision recurrence with NumPy."""
import csv
from decimal import Decimal, localcontext
import unittest

import numpy as np

from classifier import DATA, fit, load, predict


def examples(filename):
    with (DATA / filename).open(newline="", encoding="utf-8") as stream:
        return [(tuple(Decimal(r[key]) for key in ("x1", "x2")) + (Decimal(1),),
                 int(r["y"])) for r in csv.DictReader(stream)]


def score(row, weights):
    return sum(x * w for x, w in zip(row, weights, strict=True))


def decimal_states(rows, steps):
    with localcontext() as context:
        context.prec = 70
        weights = (Decimal(0),) * 3
        for _ in range(steps):
            gradient = [Decimal(0)] * 3
            for row, label in rows:
                # Direct sigmoid with p - y, independent of the signed-margin
                # reformulation in the array implementation.
                probability = 1 / (1 + (-score(row, weights)).exp())
                for i, x in enumerate(row):
                    gradient[i] += (probability - label) * x
            weights = tuple(w - g / len(rows)
                            for w, g in zip(weights, gradient, strict=True))
            yield weights


class PrecisionComparison(unittest.TestCase):
    def test_every_update_and_held_out_decisions(self):
        x, y = load("train.csv")
        hx, hy = load("test.csv")
        for step, state in enumerate(decimal_states(examples("train.csv"), 40), 1):
            with self.subTest(step=step):
                np.testing.assert_allclose(fit(x, y, steps=step), tuple(map(float, state)),
                                           rtol=0, atol=3e-14)
        direct_predictions = [int(score(row, state) >= 0) for row, _ in examples("test.csv")]
        np.testing.assert_array_equal(direct_predictions, hy)
        np.testing.assert_array_equal(predict(hx, fit(x, y)), direct_predictions)
