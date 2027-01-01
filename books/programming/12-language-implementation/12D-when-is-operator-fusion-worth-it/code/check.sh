#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
evidence=$(realpath -m ../evidence)
mkdir -p "$evidence"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mlir-opt-19 --version
clang++-18 --version | head -n 1
g++-13 --version | head -n 1
mlir-opt-19 chain.mlir --convert-arith-to-llvm --convert-func-to-llvm \
    > "$evidence/chain.llvm.mlir"
mlir-translate-19 --mlir-to-llvmir "$evidence/chain.llvm.mlir" > "$evidence/chain.ll"
clang++-18 -Wno-override-module -c -x ir "$evidence/chain.ll" -o "$tmp/chain.o"
g++-13 -std=c++20 -O3 -Wall -Wextra -Werror host.cpp "$tmp/chain.o" -o "$tmp/host"
"$tmp/host" ../data/chains.txt "$evidence/cpu_pairs.csv"
printf 'bad 0 2\n' > "$tmp/bad.txt"
set +e
"$tmp/host" "$tmp/bad.txt" "$tmp/bad.csv"
rc=$?
set -e
test "$rc" = 3
nvcc_bin=$(command -v "${NVCC:-nvcc}")
"$nvcc_bin" --version
"$nvcc_bin" -std=c++17 -O3 -arch="${CUDA_ARCH:-sm_80}" -ccbin g++-13 \
    device.cu -o "$tmp/device"
"$nvcc_bin" -std=c++17 -O3 -ptx -arch="${CUDA_ARCH:-sm_80}" -ccbin g++-13 \
    device.cu -o "$evidence/device.ptx"
set +e
"$tmp/device" ../data/chains.txt > "$tmp/gpu_pairs.csv" 2> "$evidence/gpu-probe.log"
rc=$?
set -e
cat "$evidence/gpu-probe.log"
if [ "$rc" = 0 ]; then
    cp "$tmp/gpu_pairs.csv" "$evidence/"
elif [ "$rc" != 77 ]; then
    exit "$rc"
fi
printf 'CUDA probe exit: %s\n' "$rc"
