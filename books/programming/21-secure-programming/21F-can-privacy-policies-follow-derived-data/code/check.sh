#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
rustup toolchain install 1.85.1 --profile minimal
rustup run 1.85.1 rustc --version
sqlite3 --version
python3 --version
rustup run 1.85.1 rustc --edition=2021 -D warnings "$root/code/query.rs" -o "$tmp/query"
test "$("$tmp/query" policy public)" = allow
test "$("$tmp/query" policy private)" = deny
if "$tmp/query" policy unexpected; then exit 1; fi
"$tmp/query" audit "$root/data/rows.csv" > "$root/evidence/matches.csv"
(cd "$root" && sqlite3 -batch -bail :memory: < code/join.sql) | tr -d '\r' > "$tmp/sql.csv"
diff -u "$tmp/sql.csv" "$root/evidence/matches.csv"
python3 "$root/code/review.py"
