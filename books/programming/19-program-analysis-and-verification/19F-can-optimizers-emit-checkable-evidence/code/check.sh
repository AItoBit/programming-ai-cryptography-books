#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$root/evidence"
mlir=$(command -v mlir-opt-18)
"$mlir" --version | tee "$root/evidence/mlir-version.txt"
g++ --version | tee "$root/evidence/cxx-version.txt"
python3 --version
lscpu > "$root/evidence/host.txt"
g++ -std=c++17 -O2 -pedantic -Wall -Wextra -Werror "$root/code/check.cpp" -o "$scratch/checker"
python3 "$root/code/replay.py" "$mlir" "$scratch/checker"
