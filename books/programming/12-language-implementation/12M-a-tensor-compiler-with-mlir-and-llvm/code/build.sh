#!/usr/bin/env bash
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
out="${1:?usage: build.sh OUTPUT_DIR [TILE]}"
tile="${2:-2}"
mkdir -p "$out"
python3 "$here/generate.py" --tile "$tile" > "$out/input.mlir"
"${MLIR_OPT:-mlir-opt-19}" "$out/input.mlir" --convert-linalg-to-loops \
    -o "$out/loops.mlir"
"${MLIR_OPT:-mlir-opt-19}" "$out/loops.mlir" \
    --convert-scf-to-cf --expand-strided-metadata --convert-to-llvm \
    --reconcile-unrealized-casts -o "$out/llvm-dialect.mlir"
"${MLIR_TRANSLATE:-mlir-translate-19}" --mlir-to-llvmir "$out/llvm-dialect.mlir" \
    -o "$out/kernel.ll"
"${LLC:-llc-19}" -filetype=obj -O=0 -relocation-model=pic "$out/kernel.ll" \
    -o "$out/kernel.o"
"${CXX:-c++}" -std=c++20 -O2 -Wall -Wextra -Werror "$here/runner.cpp" \
    "$out/kernel.o" -o "$out/run"
