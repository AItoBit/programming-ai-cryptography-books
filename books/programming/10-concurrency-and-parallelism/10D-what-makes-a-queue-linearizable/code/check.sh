#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
rustc --version
python3 --version
rustc -D warnings -O --edition=2021 code/history.rs -o "$temp/history"
python3 code/oracle.py "$temp/history" data
