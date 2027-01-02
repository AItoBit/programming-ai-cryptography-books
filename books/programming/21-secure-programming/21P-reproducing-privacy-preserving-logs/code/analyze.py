import csv
import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
build = Path(sys.argv[1]).resolve()
commands = {
    "python": [sys.executable, str(ROOT / "code/run.py")],
    "go": [str(build / "redact")],
    "java": ["java", "-cp", str(build), "Redact"],
}
source = ROOT / "data/inputs.tsv"
with source.open() as stream:
    rows = list(csv.DictReader(stream, delimiter="\t"))
out = ROOT / "evidence"
negative = build / "invalid.tsv"
negative.write_text("id\tevent\tdiagnostic\tcorrelation\tprivate_id\tmessage\n"
                    "case-20\tUSER-REJECT\t-\t-\tUSER-22\tprivate\n")
summary = []
for runtime, command in commands.items():
    bad = subprocess.run([*command, "review", str(negative)], capture_output=True)
    assert bad.returncode == 2 and bad.stdout == b"" and b"USER-REJECT" not in bad.stderr
    for mode in ("minimal", "review"):
        observed = subprocess.run([*command, mode, str(build / "fixture.tsv")],
                                  check=True, text=True, capture_output=True)
        assert observed.stderr == ""
        result = [json.loads(line) for line in observed.stdout.splitlines()]
        assert len(result) == len(rows)
        omitted = retained = 0
        for record, row in zip(result, rows):
            expected = {"case": row["id"], "event": row["event"]}
            if mode == "review":
                if row["approved_diagnostic"] != "-":
                    expected["diagnostic"] = row["approved_diagnostic"]
                if row["approved_correlation"] != "-":
                    expected["correlation"] = row["approved_correlation"]
            assert row["private_id"] not in json.dumps(record)
            normalized = dict(record)
            if runtime == "go":
                assert normalized.pop("msg") == "redacted" and normalized.pop("level") == "INFO"
                assert normalized.pop("time")
            assert normalized == expected, (runtime, mode, normalized, expected)
            omitted += row["diagnostic"] != "-" and "diagnostic" not in expected
            retained += "correlation" in expected
        (out / f"{runtime}-{mode}.jsonl").write_text(observed.stdout)
        summary.append((runtime, mode, len(rows), omitted, retained, 0))
with (out / "summary.csv").open("w") as handle:
    writer = csv.writer(handle, lineterminator="\n")
    writer.writerow(["runtime", "policy", "records", "omitted_diagnostics",
                     "retained_synthetic_correlations", "retained_private_ids"])
    writer.writerows(summary)
print((out / "summary.csv").read_text(), end="")
