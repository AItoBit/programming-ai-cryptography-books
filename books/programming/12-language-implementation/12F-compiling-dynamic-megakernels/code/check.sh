#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p ../evidence
evidence=$(realpath ../evidence)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mlir-opt-19 --version
clang-18 --version | head -n 1
g++-13 --version | head -n 1
python3 --version
python3 graph.py "$tmp"
python3 analyze.py --self-test
"${TRITON_PYTHON:-python3}" triton_graph.py offline "$evidence"
nvcc_bin=$(command -v "${NVCC:-nvcc}")
"$nvcc_bin" --version
"$nvcc_bin" -std=c++17 -O3 -arch="${CUDA_ARCH:-sm_80}" -ccbin g++-13 device.cu -o "$tmp/graph"
"$nvcc_bin" -std=c++17 -O3 -ptx -arch="${CUDA_ARCH:-sm_80}" -ccbin g++-13 device.cu -o "$evidence/native-cuda.ptx"
printf '2 1 1\n0 1\n0 2\n0 1 1\n1\n' > "$tmp/invalid"
set +e
"$tmp/graph" "$tmp/invalid"
rc=$?
set -e
test "$rc" = 2
for graph in chain diamond mixed; do
    set +e
    "$tmp/graph" "$evidence/$graph.schedule" > "$tmp/$graph.csv" 2> "$evidence/cuda-$graph.log"
    rc=$?
    set -e
    cat "$evidence/cuda-$graph.log"
    if [ "$rc" = 77 ]; then
        printf 'CUDA %s probe exit: 77\n' "$graph"
    elif [ "$rc" = 0 ]; then
        cp "$tmp/$graph.csv" "$evidence/cuda-$graph.csv"
    else
        exit "$rc"
    fi
done
