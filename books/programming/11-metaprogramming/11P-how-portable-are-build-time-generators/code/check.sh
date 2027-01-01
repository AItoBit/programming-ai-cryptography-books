#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
nim --version | sed -n '1,2p'
crystal --version
ldc2 --version | sed -n '1,5p'
python3 --version
lscpu | awk '/^CPU\(s\):|^Model name:/ {print}'
python3 code/measure.py code data evidence "$work"
