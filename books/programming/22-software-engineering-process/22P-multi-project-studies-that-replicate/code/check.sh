#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
git --version
sqlite3 --version
Rscript --version 2>&1
mkdir -p data
if [[ "$#" -eq 1 && "$1" == "--collect" ]]; then
    python3 --version
    python3 code/collect.py
    bash code/provenance.sh
elif [[ "$#" -ne 0 ]]; then
    printf 'Usage: bash code/check.sh [--collect]\n' >&2
    exit 2
fi
while IFS=, read -r path digest; do
    if [[ "$path" == file ]]; then continue; fi
    [[ "$(git hash-object --no-filters "$path")" == "$digest" ]]
done < data/input-blobs.csv
cp code/fixtures.csv data/interval-input.csv
trap 'rm -f data/interval-input.csv data/fixture-result.csv data/rejected.csv' EXIT
sqlite3 < code/durations.sql > data/fixture-result.csv
diff -u <(tr -d '\r' < code/expected-fixtures.csv) <(tr -d '\r' < data/fixture-result.csv)
printf 'project,number,opened_utc,first_review_utc\ninvalid,1,100,99\n' > data/interval-input.csv
if sqlite3 < code/durations.sql > data/rejected.csv 2>&1; then
    printf 'SQLite accepted an inverted interval\n' >&2
    exit 1
fi
grep -q 'CHECK constraint failed' data/rejected.csv
cp data/delays.csv data/interval-input.csv
sqlite3 < code/durations.sql > data/durations.csv
Rscript --vanilla code/analyze.R
