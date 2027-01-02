#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
javac -version 2>&1
java -version 2>&1
python3 --version
/usr/bin/Rscript --version 2>&1
javac --release 17 -Xlint:all -Werror -d "$tmp" "$root/code/MutationLab.java"
python3 "$root/code/lab.py" "$tmp" "$root/evidence"
/usr/bin/Rscript --vanilla "$root/code/report.R" \
  "$root/evidence/budgets.csv" "$root/evidence/report.csv"
