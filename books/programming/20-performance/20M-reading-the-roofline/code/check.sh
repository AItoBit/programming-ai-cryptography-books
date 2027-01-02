#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
gcc --version | head -1
python3 --version
lscpu > "$root/evidence/cpu.txt"
g++ -std=c++17 -O3 -march=native -Wall -Wextra -Werror "$root/code/cpu.cpp" -o "$tmp/cpu"
"$tmp/cpu" > "$root/evidence/cpu.csv"
python3 "$root/code/roof.py" "$root/evidence/cpu.csv" cpu "$root/evidence/cpu-summary.csv"
head -n -1 "$root/evidence/cpu.csv" > "$tmp/incomplete.csv"
if python3 "$root/code/roof.py" "$tmp/incomplete.csv" cpu "$tmp/invalid-summary.csv" > "$tmp/error.log" 2>&1; then
  printf 'Incomplete sample file unexpectedly accepted\n' >&2
  exit 1
fi
grep -q 'incomplete evidence' "$tmp/error.log"
printf 'Independent analyzer rejected an incomplete evidence table.\n'
nvcc --version | tee "$root/evidence/cuda-compiler.log"
nvcc -std=c++17 -O3 -gencode arch=compute_80,code=sm_80 \
  -gencode arch=compute_80,code=compute_80 "$root/code/gpu.cu" -o "$tmp/roof-cuda"
cuobjdump --list-elf "$tmp/roof-cuda" | tee "$root/evidence/cuda-object.log"
cuobjdump --list-ptx "$tmp/roof-cuda" | tee -a "$root/evidence/cuda-object.log"
status=0
"$tmp/roof-cuda" --probe > "$tmp/probe.stdout" 2> "$root/evidence/cuda-probe.log" || status=$?
test "$status" -eq 0 || test "$status" -eq 77
test ! -s "$tmp/probe.stdout"
cat "$root/evidence/cuda-probe.log"
printf 'CUDA compiled; probe status %d; device samples collected in hosted CI: 0.\n' "$status"
