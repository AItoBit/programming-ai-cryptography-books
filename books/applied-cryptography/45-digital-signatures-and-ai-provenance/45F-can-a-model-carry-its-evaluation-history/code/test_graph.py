import csv
import json
import hashlib
from pathlib import Path
import unittest

from graph import decision
from experiment import fixtures

DATA = Path(__file__).resolve().parents[1]/"data"


class GraphTests(unittest.TestCase):
    def check(self, name, *, append=b"", key="lab.pub", policy=None):
        p=(DATA/(name+".graph.json")).read_bytes()
        b=(DATA/(name+".sigstore.json")).read_bytes()
        return decision(p+append,b,(DATA/key).read_bytes(),
                        (DATA/"current.json").read_bytes() if policy is None else policy)

    def test_exact_bytes_and_key(self):
        self.assertEqual(self.check("current--current"), "accepted")
        self.assertEqual(self.check("current--current", append=b" "), "signature-failure")
        self.assertEqual(self.check("current--current", key="other.pub"), "signature-failure")

    def test_report_and_root_version_binding(self):
        self.assertEqual(self.check("current--old-version"),"stale")
        self.assertEqual(self.check("other-content--current"),"stale")
        self.assertEqual(self.check("mixed-reports"),"stale")
        self.assertEqual(self.check("older-signed-root"),"stale")

    def test_schema_and_empty_reports(self):
        self.assertEqual(self.check("duplicate-id"),"malformed")
        self.assertEqual(self.check("no-report"),"malformed")
        self.assertEqual(self.check("current--current",policy=b'{"model":{},"model":{}}'),"malformed")

    def test_report_reconstructs_expected_fixture_labels(self):
        _, cases=fixtures()
        with (DATA/"matrix.csv").open() as stream:
            observed={r["case"]:r for r in csv.DictReader(stream)}
        self.assertEqual(len(observed), 22)
        for name, expected, _ in cases:
            self.assertEqual(self.check(name), expected)
            self.assertEqual(observed[name]["observed"],expected)
        self.assertEqual(sum(row["observed"]=="stale" for row in observed.values()),17)

    def test_current_fixture_hashes_refer_to_the_supplied_files(self):
        policy=json.loads((DATA/"current.json").read_text())
        for field in ("model","dataset"):
            digest=hashlib.sha256((DATA/(field+".bin")).read_bytes()).hexdigest()
            self.assertEqual(digest,policy[field]["sha256"])
