"""CPU geometry and arithmetic simulation. No GPU execution or timing."""
import itertools
import unittest


def cuda_columns(width, threads, unroll):
    return [
        [base + part * threads
         for base in range(lane, width, threads * unroll)
         for part in range(unroll) if base + part * threads < width]
        for lane in range(threads)
    ]


def triton_columns(width, block):
    return [list(range(lane, width, block)) for lane in range(block)]


class Geometry(unittest.TestCase):
    def test_guard_tail_and_exact_reduce(self):
        for width, block in itertools.product((1, 127, 128, 129, 1023, 4096, 4097), (128, 256, 512)):
            layouts = [triton_columns(width, block), *(cuda_columns(width, block, u) for u in (1, 2))]
            for lanes in layouts:
                self.assertEqual(sorted(itertools.chain.from_iterable(lanes)), list(range(width)))
                for row in (0, 256, 508):
                    values = [(17 * row + 13 * col) % 23 - 11 for col in range(width)]
                    partial = [sum(values[col] for col in lane) for lane in lanes]
                    self.assertLessEqual(sum(map(abs, values)), 2**24)
                    self.assertEqual(sum(partial), sum(values))

    def test_exact_fixture(self):
        values = [(13 * col) % 23 - 11 for col in range(5)]
        self.assertEqual(values, [-11, 2, -8, 5, -5])
        self.assertEqual(sum(values), -17)


if __name__ == "__main__":
    unittest.main()
