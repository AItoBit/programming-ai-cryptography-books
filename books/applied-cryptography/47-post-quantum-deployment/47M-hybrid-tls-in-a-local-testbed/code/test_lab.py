import csv
import json
from pathlib import Path
import unittest

from lab import CLASSIC, GROUP_ID, HYBRID, checked_success, parse_ssl_client, parse_summary


DATA = Path(__file__).resolve().parents[1]/"data"


def read_table(name):
    with (DATA/name).open(encoding="utf-8") as stream:
        return list(csv.DictReader(stream))


class TestLabs(unittest.TestCase):
    def test_registry_and_openssl_observation(self):
        self.assertEqual(GROUP_ID[HYBRID], 4588)
        parts = (DATA/"openssl-client.txt").read_text().split("=== X25519MLKEM768 ===")
        self.assertTrue(parse_ssl_client(parts[0], CLASSIC))
        self.assertTrue(parse_ssl_client(parts[1], HYBRID))
        self.assertFalse(parse_ssl_client(parts[0], HYBRID))
        self.assertFalse(parse_ssl_client(parts[1].replace("Verification: OK", ""), HYBRID))

    def test_fail_closed_controls(self):
        rows = {x["case"]: x for x in read_table("negative.csv")}
        self.assertEqual(set(rows), {"hostname", "trust", "no_common_group"})
        self.assertTrue(all(row["success"] == "False" and row["verified_chains"] == "0"
                            for row in rows.values()))
        self.assertEqual(rows["hostname"]["category"], "hostname")
        self.assertEqual(rows["trust"]["category"], "trust")
        self.assertEqual(rows["no_common_group"]["group"], "0")
        self.assertEqual(rows["hostname"]["group"], "4588")

    def test_measurement_shape_and_summary_replay(self):
        rows = read_table("paired.csv")
        self.assertEqual(len(rows), 60)
        for row in rows:
            self.assertEqual(row["success"], "True")
            self.assertEqual(row["resumed"], "False")
            self.assertGreater(int(row["verified_chains"]), 0)
            self.assertEqual(int(row["group"]), GROUP_ID[row["group_name"]])
        result = parse_summary(rows)
        self.assertEqual(result, json.loads((DATA/"summary.json").read_text()))
        values = result["groups"]
        self.assertEqual(values[HYBRID]["written"]["median"] - values[CLASSIC]["written"]["median"], 1184)

    def test_analysis_small_fixture_and_invalid_pairs(self):
        def row(b, g, dt):
            return dict(block=b, group_name=g, elapsed_ns=dt, written=3, read=2)
        fixture = [row(b, g, dt) for b, pair in enumerate([(5, 7), (10, 8), (9, 12)])
                   for g, dt in zip((CLASSIC, HYBRID), pair)]
        self.assertEqual(parse_summary(fixture)["paired_latency_delta_ns"]["median"], 2)
        with self.assertRaisesRegex(ValueError, "duplicate"):
            parse_summary(fixture+[fixture[0]])
        with self.assertRaisesRegex(ValueError, "complete"):
            parse_summary(fixture[:-1])

    def test_group_is_necessary_but_not_sufficient(self):
        evidence = dict(success=True, category="ok", group=4588, version=772, resumed=False,
                        verified_chains=1, suite="TLS_AES_128_GCM_SHA256",
                        read=1881, written=1489, elapsed_ns=900000)
        self.assertTrue(checked_success(evidence, HYBRID, client=True))
        self.assertFalse(checked_success(dict(evidence, group=29), HYBRID, client=True))
        self.assertFalse(checked_success(dict(evidence, verified_chains=0), HYBRID, client=True))
        self.assertFalse(checked_success(dict(evidence, resumed=True), HYBRID, client=True))


if __name__ == "__main__":
    unittest.main()
