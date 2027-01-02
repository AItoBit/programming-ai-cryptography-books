#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
/usr/bin/python3 --version
git --version
/usr/bin/python3 "$root/code/drift.py" "$tmp/history" "$root/evidence"
