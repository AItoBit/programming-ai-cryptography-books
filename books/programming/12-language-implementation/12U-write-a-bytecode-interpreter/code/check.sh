#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
rustc --version
python3 --version
rustc --edition=2024 -D warnings vm.rs -o "$tmp/vm"
python3 vm.py "$tmp/vm" "$tmp/program.bc" ../data/programs.json
