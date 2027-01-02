#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$root/evidence"
python3 --version
julia --startup-file=no "$root/code/oracles.jl" "$root/data/maximum-grid-index.txt" \
  2> >(tee "$root/evidence/julia-version.log" >&2) > "$root/evidence/results.csv"
python3 "$root/code/score.py" "$root/evidence/results.csv" "$root/evidence/alarms.csv"
