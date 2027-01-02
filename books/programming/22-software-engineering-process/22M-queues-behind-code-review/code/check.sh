#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1
export LC_ALL=C
python3 --version
sqlite3 --version
Rscript --version 2>&1
python3 -m unittest discover -s code -p 'test_*.py' -v 2>&1
python3 code/simulate.py data
sqlite3 < code/summary.sql > data/summary.csv
python3 - <<'PY'
from pathlib import Path
def normalized(path):
    return Path(path).read_text().splitlines()
assert normalized("data/summary.csv") == normalized("data/oracle.csv")
print("SQLite and Python agree on all 180 grouped rows.")
PY
python3 code/lab_cases.py
sqlite3 < code/lab_cases.sql
Rscript --vanilla code/lab_cases.R
Rscript --vanilla code/paired.R data/summary.csv
