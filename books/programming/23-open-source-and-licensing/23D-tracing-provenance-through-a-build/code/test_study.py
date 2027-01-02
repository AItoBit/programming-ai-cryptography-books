import tempfile
from pathlib import Path
import unittest

from study import Build, leaf_reachability

class ProvenanceTests(unittest.TestCase):
    def test_transitive_and_unused_source(self):
        build = Build({"read": ("pkg", "x"), "ignored": ("pkg", "y")},
                      {"intermediate": ["read"], "out": ["intermediate"]}, "out")
        with tempfile.TemporaryDirectory() as d:
            edges = build.generate(Path(d))
            self.assertEqual(leaf_reachability("out", build.sources, edges), {"read"})
            self.assertEqual((Path(d) / "out.txt").read_text(), "x\n")

    def test_cycle_unknown_and_dual_type(self):
        cases = [
            Build({}, {"out": ["cycle"], "cycle": ["out"]}, "out"),
            Build({}, {"out": ["missing"]}, "out"),
            Build({"out": ("pkg", "x")}, {"out": []}, "out"),
        ]
        for build in cases:
            with self.assertRaises(ValueError):
                build.validate()

    def test_shared_leaves_are_sets(self):
        edges = {("out", "a"), ("out", "b"), ("a", "file"), ("b", "file")}
        self.assertEqual(leaf_reachability("out", {"file"}, edges), {"file"})
