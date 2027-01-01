#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p data
lean --version
(
  cd lean
  lake build
  lake env lean --run Run.lean
)
test "$(wc -l < data/corpus.csv)" -eq 1267
