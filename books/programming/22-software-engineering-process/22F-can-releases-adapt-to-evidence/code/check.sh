#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
export PYTHONDONTWRITEBYTECODE=1
export GOTOOLCHAIN=local
go version
python3 --version
python3 -m unittest discover -s code -p 'test_*.py' -v 2>&1
mkdir -p data
(cd code && gofmt -l . | diff -u /dev/null - && go test -v ./... && go run . ../data/rollouts.csv)
temp=$(mktemp)
trap 'rm -f "$temp"' EXIT
python3 code/rollout.py "$temp"
cmp data/rollouts.csv "$temp"
printf 'Python and Go generated identical CSV ledgers.\n'
python3 code/analyze.py
