#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
python3 --version
git --version
python3 "$root/code/replay.py" "$root/evidence"
sqlite3 --version
sqlite3 -header -csv "$root/evidence/replay.sqlite" <"$root/code/report.sql" >"$root/evidence/sql-summary.csv"
