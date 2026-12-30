#!/usr/bin/env bash
# Run from any directory. The checked-in evidence is read only.
set -euo pipefail
export PYTHONDONTWRITEBYTECODE=1
root=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
cd "$root"
cp -R code data "$scratch/"
mkdir -p "$scratch/lean" "$scratch/evidence"
cp lean/*.lean lean/lean-toolchain "$scratch/lean/"
cd "$scratch"
python code/generate.py
cmp lean/Certificates.lean "$root/lean/Certificates.lean"
export LEAN_PATH=".${LEAN_PATH:+:$LEAN_PATH}"
(
  cd lean
  lean --version
  lean -j1 -o Bounds.olean Bounds.lean
  lean -j1 -o Certificates.olean Certificates.lean
  lean -j1 -o Correspondence.olean Correspondence.lean
  lean -j1 Audit.lean > ../evidence/lean.log
  cmp ../evidence/lean.log "$root/evidence/lean.log"
  lean -j1 --run Measure.lean > ../evidence/measure.log
)
"${CXX:-g++}" -std=c++17 -O2 -Wall -Wextra -Werror code/trace.cpp -o trace
./trace > evidence/trace.csv
cmp evidence/trace.csv "$root/evidence/trace.csv"
"${MLIR_OPT:-mlir-opt-19}" code/copy.mlir --canonicalize --cse --verify-each -o evidence/canonical.mlir
flags=(-std=c++17 -arch=sm_80)
if [[ -n "${CUDA_HOST_HEADERS:-}" ]]; then
  flags+=(-isystem "$CUDA_HOST_HEADERS" -isystem "$CUDA_HOST_HEADERS/x86_64-linux-gnu")
fi
"${NVCC:-nvcc}" "${flags[@]}" -ptx code/copy.cu -o evidence/copy.ptx
"${NVCC:-nvcc}" "${flags[@]}" -cubin code/copy.cu -o copy.cubin
test -s copy.cubin
cat evidence/measure.log
python code/review.py "$@"
