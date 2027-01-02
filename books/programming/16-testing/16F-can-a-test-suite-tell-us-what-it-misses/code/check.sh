#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
rustc --version
python3 --version
rustc --edition=2021 -D warnings "$root/code/sensor.rs" -o "$tmp/sensor"
python3 "$root/code/study.py" "$tmp/sensor" "$root/evidence"
rustc --edition=2021 -D warnings --test "$root/code/sensor.rs" -o "$tmp/sensor-tests"
"$tmp/sensor-tests"
