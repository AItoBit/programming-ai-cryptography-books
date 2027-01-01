#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
mkdir -p data evidence
g++-13 --version | sed -n '1p'
g++-13 -std=c++17 -O2 -Wall -Wextra -Werror -pedantic code/simulate.cpp -o "$temp/sim"
"$temp/sim" > data/simulation.csv
python3 code/verify_simulation.py data/simulation.csv | tee data/simulation-summary.csv
if [[ -n "${NVCC:-}" ]]; then
  "$NVCC" --version
  "$NVCC" -std=c++17 -ccbin g++-13 -arch=sm_80 -O2 code/prefetch.cu -o "$temp/device"
  set +e
  "$temp/device" > "$temp/device.csv" 2> evidence/device.log
  result=$?
  set -e
  cat evidence/device.log
  if [[ $result -eq 77 ]]; then
    echo "CUDA compilation succeeded; this system did not execute kernels"
  elif [[ $result -eq 0 ]]; then
    cp "$temp/device.csv" data/device.csv
    echo "CUDA device execution and per-element checks completed"
  else
    exit "$result"
  fi
fi
