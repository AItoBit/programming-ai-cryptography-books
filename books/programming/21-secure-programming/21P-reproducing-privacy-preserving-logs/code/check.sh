#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
python3 --version
go version
java -version 2>&1
javac -version
go build -o "$tmp/redact" "$root/code/main.go"
javac -Xlint:all -Werror -d "$tmp" "$root/code/Redact.java"
cut -f1-6 "$root/data/inputs.tsv" > "$tmp/fixture.tsv"
python3 "$root/code/analyze.py" "$tmp"
