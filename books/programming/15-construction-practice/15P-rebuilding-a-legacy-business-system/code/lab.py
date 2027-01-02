"""Use the same fixture through three executables, then restart their receipts."""
import csv
import json
import platform
from pathlib import Path
import sqlite3
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
workspace = Path(sys.argv[1])
fixture = json.loads((root / "data/wire.json").read_text())
rows = [entry[1] for entry in fixture]
expected = [entry[2] for entry in fixture]
wire_input = "\n".join(rows + ["END", ""])
print(f"Python harness {platform.python_version()}; SQLite library {sqlite3.sqlite_version}")
sql = (root / "code/charges.sql").read_text()
journal = (root / "code/journal.sql").read_text()


def from_sql():
    with sqlite3.connect(":memory:") as db:
        db.execute("CREATE TABLE records(position INTEGER PRIMARY KEY, raw TEXT NOT NULL)")
        db.executemany("INSERT INTO records VALUES(?, ?)", enumerate(rows))
        db.executescript(sql)
        return [row[0] for row in db.execute("SELECT result FROM charges ORDER BY position")]


def persist(path, entries, commit):
    db = sqlite3.connect(path)
    try:
        db.execute("BEGIN")
        db.executemany(
            "INSERT INTO receipt VALUES (?, ?, ?, ?) ON CONFLICT(id) DO NOTHING",
            entries,
        )
        if commit:
            db.commit()
    finally:
        db.close()


def snapshot(path):
    with sqlite3.connect(path) as db:
        return db.execute("SELECT * FROM receipt ORDER BY id").fetchall()


def replay(name, results):
    db_path = workspace / f"{name}.db"
    with sqlite3.connect(db_path) as db:
        db.executescript(journal)
    receipts = []
    for source, result in zip(rows, results, strict=True):
        if result.startswith("ok|"):
            _, record_id, charge, memo = result.split("|")
            receipts.append((record_id, source.rstrip(" "), int(charge), memo))

    persist(db_path, receipts[:3], commit=True)
    assert snapshot(db_path) == receipts[:3]
    persist(db_path, receipts[3:6], commit=False)
    assert snapshot(db_path) == receipts[:3]
    persist(db_path, receipts, commit=True)
    assert snapshot(db_path) == receipts[:7]
    persist(db_path, receipts, commit=True)
    assert snapshot(db_path) == receipts[:7]
    try:
        # Keep the same key and charge but present a different source record.
        id_, _, charge, memo = receipts[0]
        persist(db_path, [("9999", "new", 1, "temp"), (id_, "changed", charge, memo)], True)
    except sqlite3.IntegrityError as exc:
        assert "conflicting receipt replay" in str(exc)
    else:
        raise AssertionError("same id with changed payload was accepted")
    assert snapshot(db_path) == receipts[:7]
    return len(receipts[:7])


def run(command):
    return subprocess.run(command, input=wire_input, text=True, capture_output=True,
                          check=True, timeout=20).stdout.splitlines()


implementations = {
    "COBOL": run([str(workspace / "ledger-cobol")]),
    "Java": run(["java", "-cp", str(workspace), "Ledger"]),
    "SQL": from_sql(),
}
with (root / "evidence/cases.csv").open("w", newline="") as output:
    result_csv = csv.writer(output)
    result_csv.writerow(["case", "port", "expected", "observed"])
    for name, results in implementations.items():
        if len(results) != len(fixture):
            raise AssertionError((name, "incorrect record count", results))
        for (case, _, want), got in zip(fixture, results, strict=True):
            result_csv.writerow([case, name, want, got])
            if got != want:
                raise AssertionError((name, case, want, got))
        final_rows = replay(name.lower(), results)
        print(f"{name}: {len(fixture)} wire cases; {final_rows} committed rows; "
              "uncommitted batch lost, committed replay stable, conflicting batch rolled back")
