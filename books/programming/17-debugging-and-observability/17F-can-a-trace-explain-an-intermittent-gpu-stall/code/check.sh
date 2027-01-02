#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
python3 --version
c++ --version | sed -n '1p'
c++ -std=c++17 -Wall -Wextra -Werror "$root/code/model.cpp" -o "$tmp/model"
"$tmp/model"
python3 "$root/code/analyze.py" "$root/data/synthetic.csv" "$root/evidence/synthetic-results.json" --self-test
nvcc --version
nvcc -std=c++17 -arch=sm_80 -I "$CUDA_HOME/include" -c "$root/code/trace.cu" -o "$tmp/trace.o"
test -s "$tmp/trace.o"
stat -c 'CUDA sm_80 host/device object: %s bytes (offline)' "$tmp/trace.o"
if command -v nvidia-smi >/dev/null && nvidia-smi -L >"$tmp/devices" 2>&1; then
    echo 'Device enumeration available; run the authorized measurement protocol separately.'
else
    echo 'CUDA hardware execution not performed; no authorized CUDA runner is configured.'
fi
