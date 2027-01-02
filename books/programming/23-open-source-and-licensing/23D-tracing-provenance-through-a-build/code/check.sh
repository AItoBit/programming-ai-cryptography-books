#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1 LC_ALL=C
python3 --version
mkdir -p data
if ! command -v souffle >/dev/null; then bash code/install-souffle.sh; fi
souffle --version
python3 -m unittest discover -s code -v 2>&1
python3 code/study.py
for build in report bundle; do
    souffle -F "data/$build" -D "data/$build" code/provenance.dl
    sort -u "data/$build/Observed.csv" | diff -u "data/$build/expected.tsv" -
done
cat data/summary.csv
