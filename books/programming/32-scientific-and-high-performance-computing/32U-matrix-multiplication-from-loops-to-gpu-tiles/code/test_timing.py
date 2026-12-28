import unittest

from timing import logical_reads, summarize


class TimingTests(unittest.TestCase):
    def test_aligned_and_partial_load_counts(self):
        self.assertEqual(logical_reads(16, 16, 16, 16), (8192, 512))
        self.assertEqual(logical_reads(17, 19, 21, 16), (13566, 1444))
        with self.assertRaises(ValueError):
            logical_reads(2, 3, 4, 0)

    def test_medians_and_ranges_of_synthetic_samples(self):
        rows = ["Device metadata\n", "kernel,sample,ms_per_launch\n"]
        for i in range(7):
            rows.extend([f"naive,{i},{10 + i}\n", f"tiled,{i},{5 + i}\n"])
        self.assertEqual(summarize(rows), (13, 8, (10, 16), (5, 11)))

    def test_reject_invalid_or_incomplete_table(self):
        header = "kernel,sample,ms_per_launch"
        for rows in ([], [header], [header, "naive,0,nan"],
                     [header, "tiled,0,1", "tiled,0,2"]):
            with self.subTest(rows=rows), self.assertRaises(ValueError):
                summarize(rows)
