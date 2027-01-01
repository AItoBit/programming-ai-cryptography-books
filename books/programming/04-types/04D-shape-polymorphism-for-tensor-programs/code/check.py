"""Enumerate the same labelled shape pairs under each assignment."""
import csv
from itertools import product
import sys
import unittest

import numpy as np
from shapes import broadcast, evaluate, normal, reshape_supported


class Exercises(unittest.TestCase):
    def test_right_alignment(self):
        self.assertEqual(broadcast(("a", 1, 3), (2, 3)), ("a", 2, 3))
        self.assertEqual(broadcast((), (0, "b")), (0, "b"))
        self.assertEqual(broadcast((0,), (1,)), (0,))
        self.assertIsNone(broadcast((2,), (0,)))

    def test_symbolic_rejection(self):
        self.assertIsNone(broadcast(("a",), ("b",)))
        self.assertEqual(np.broadcast_shapes((2,), (2,)), (2,))
        self.assertIsNone(broadcast(("a",), (2,)))
        self.assertFalse(reshape_supported(("a", "a"), ("b",)))

    def test_monomials(self):
        self.assertEqual(normal((2, "a", 3, "b")), (6, (("a", 1), ("b", 1))))
        self.assertTrue(reshape_supported((2, "a", 3, "b"), ("b", 6, "a")))
        self.assertTrue(reshape_supported((0, "a"), ("b", 0, "b")))
        self.assertEqual(normal(()), (1, ()))
        self.assertTrue(reshape_supported((), (1, 1)))
        self.assertFalse(reshape_supported(("a", "a"), ("a",)))

    def test_actual_values(self):
        array = np.arange(24).reshape(2, 3, 2, 2)
        expected = array.ravel(order="C").tolist()
        self.assertEqual(array.reshape(2, 6, 2).ravel(order="C").tolist(), expected)
        a = np.arange(3).reshape(1, 1, 3)
        b = np.array([10, 20]).reshape(2, 1)
        total = a + b
        self.assertEqual(total.shape, (1, 2, 3))
        self.assertEqual(total.tolist(), [[[10,11,12],[20,21,22]]])
        self.assertEqual((np.empty((0,)) + np.ones((1,))).shape, (0,))

    def test_input_domain(self):
        for invalid in [(-1,), (True,), (1.0,), ("",), ("a-b",)]:
            with self.assertRaises(ValueError):
                broadcast(invalid, ())
            with self.assertRaises(ValueError):
                reshape_supported(invalid, ())
        with self.assertRaises(ValueError):
            evaluate(("a",), {"a": -1})


def oracle_broadcast(a, b):
    try:
        return np.broadcast_shapes(a, b)
    except ValueError:
        return None

def oracle_reshape(a, b):
    try:
        return np.empty(a, dtype=np.uint8).reshape(b).shape == b
    except ValueError:
        return False

def measure():
    alphabet = (0, 1, 2, "a", "b")
    shapes = [s for rank in range(3) for s in product(alphabet, repeat=rank)]
    pairs = [(s,t,broadcast(s,t),reshape_supported(s,t)) for s,t in product(shapes,repeat=2)]
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("a","b","operation","cases","valid","accepted","valid_rejected","invalid_accepted"))
    for va, vb in product(range(3), repeat=2):
        assignment = {"a":va,"b":vb}
        counters = {op:[0,0,0,0] for op in ("broadcast","reshape")}
        values = {s: evaluate(s,assignment) for s in shapes}
        for s, t, result, reshaped in pairs:
            a, b = values[s], values[t]
            inferred = None if result is None else evaluate(result, assignment)
            want = oracle_broadcast(a, b)
            if inferred is not None:
                assert inferred == want, (s,t,assignment,inferred,want)
            for key, actual, expected in (
                ("broadcast", inferred is not None, want is not None),
                ("reshape", reshaped, oracle_reshape(a, b)),
            ):
                counter = counters[key]
                counter[0] += expected
                counter[1] += actual
                counter[2] += expected and not actual
                counter[3] += actual and not expected
        for op, stats in counters.items():
            assert stats[3] == 0
            writer.writerow((va,vb,op,len(pairs),*stats))

if __name__ == "__main__":
    if sys.argv[1:] == ["--measure"]:
        measure()
    else:
        unittest.main()

