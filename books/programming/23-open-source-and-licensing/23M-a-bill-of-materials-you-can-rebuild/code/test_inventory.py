import csv
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from inventory import ROOT, classify, read_npm, read_python, write_inventory


class InventoryTests(unittest.TestCase):
    def test_exact_fixture_and_determinism(self):
        rows = [*read_npm(ROOT / "npm-lock.json"), *read_python(ROOT / "python")]
        with TemporaryDirectory() as directory:
            out = Path(directory)
            write_inventory(rows, out)
            first = (out / "bom.spdx.json").read_bytes()
            write_inventory(reversed(rows), out)
            self.assertEqual(first, (out / "bom.spdx.json").read_bytes())
            self.assertEqual((out / "inventory.csv").read_bytes(), (ROOT / "expected.csv").read_bytes())
            bom = json.loads(first)
            chime = [p for p in bom["packages"] if p["name"] == "chime"]
            self.assertEqual(len({p["SPDXID"] for p in chime}), 2)
            self.assertEqual({p["licenseDeclared"] for p in chime}, {"NOASSERTION", "Apache-2.0"})

    def test_unknown_and_legacy(self):
        self.assertEqual(classify(""), ("NOASSERTION", "missing"))
        self.assertEqual(classify(None, legacy=True), ("NOASSERTION", "legacy"))
        self.assertEqual(classify("MIT OR Apache-2.0"), ("NOASSERTION", "unsupported"))

    def test_input_rejection(self):
        with TemporaryDirectory() as directory:
            tmp = Path(directory) / "lock.json"
            tmp.write_text('{"lockfileVersion": 2}')
            with self.assertRaises(ValueError):
                list(read_npm(tmp))
            rows = list(read_npm(ROOT / "npm-lock.json"))
            with self.assertRaises(ValueError):
                write_inventory(rows + rows[:1], Path(directory))


if __name__ == "__main__":
    unittest.main()
