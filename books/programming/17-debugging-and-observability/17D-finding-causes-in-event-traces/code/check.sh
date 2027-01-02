#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$root/evidence"
python3 --version
/usr/bin/Rscript --version 2>&1
python3 "$root/code/simulate.py" "$root/data/design.json" "$root/evidence"
/usr/bin/Rscript --vanilla "$root/code/analyze.R" "$root/evidence/episodes.csv" \
    "$root/evidence/events.csv" "$root/evidence/comparison.csv"
