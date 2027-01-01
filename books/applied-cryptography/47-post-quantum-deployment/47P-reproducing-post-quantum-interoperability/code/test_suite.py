import csv
import gzip
import json
from pathlib import Path
import unittest

from suite import pkcs8, spki, tlv

DATA = Path(__file__).resolve().parents[1]/"data"


class EvidenceTests(unittest.TestCase):
    def test_der_boundaries(self):
        self.assertEqual(tlv(4, bytes(127))[:2], bytes.fromhex("047f"))
        self.assertEqual(tlv(4, bytes(128))[:3], bytes.fromhex("048180"))
        self.assertEqual(tlv(4, bytes(2400))[:4], bytes.fromhex("04820960"))

    def test_exact_container_payloads(self):
        key = bytes([1, 2, 3])
        self.assertTrue(pkcs8(key).endswith(bytes.fromhex("04050403010203")))
        self.assertTrue(spki(key).endswith(bytes.fromhex("030400010203")))

    def test_report_matches_manifest(self):
        with gzip.open(DATA/"vectors.jsonl.gz", "rt") as source:
            official = {(r["kind"], str(r["tcId"])): r["expected"]
                        for line in source if (r := json.loads(line))}
        with (DATA/"results.csv").open() as source:
            rows = list(csv.DictReader(source))
        self.assertEqual(sum(r["kind"] == "kem" for r in rows), 10)
        self.assertEqual(sum(r["kind"] == "dsa" for r in rows), 15)
        self.assertEqual(sum(r["kind"] not in {"kem","dsa"} for r in rows), 2)
        self.assertEqual(len(official), 25)
        for row in rows:
            key = row["kind"], row["tcId"]
            if row["kind"] == "dsa":
                self.assertEqual(row["expected"], str(official[key]).lower())
            elif row["kind"] == "kem":
                self.assertEqual(len(bytes.fromhex(official[key])), 32)
                self.assertEqual(row["expected"], "true")
            self.assertEqual(row["expected"], row["openssl"])
            self.assertEqual(row["expected"], row["java"])
