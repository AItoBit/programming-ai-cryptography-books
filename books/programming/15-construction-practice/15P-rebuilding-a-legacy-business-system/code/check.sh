#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
export LC_ALL=C
cobc --version | sed -n '1p'
javac -version
sqlite3 --version
cobc -Wall -x -free "$root/code/ledger.cob" -o "$tmp/ledger-cobol"
javac --release 17 -Xlint:all -Werror -d "$tmp" "$root/code/Ledger.java"
/usr/bin/python3 "$root/code/lab.py" "$tmp"
