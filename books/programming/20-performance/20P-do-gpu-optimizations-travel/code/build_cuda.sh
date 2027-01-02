#!/usr/bin/env bash
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
out="${1:?usage: build_cuda.sh EXECUTABLE}"
mkdir -p "$(dirname -- "$out")"
headers=()
if [ -n "${CUDA_HOST_HEADERS:-}" ]; then
    headers=(-isystem "$CUDA_HOST_HEADERS" -isystem "$CUDA_HOST_HEADERS/x86_64-linux-gnu")
fi
"${NVCC:-nvcc}" -std=c++17 -O3 "${headers[@]}" \
    -gencode arch=compute_80,code=sm_80 -gencode arch=compute_90,code=sm_90 \
    "$here/cuda_bench.cu" -o "$out"
