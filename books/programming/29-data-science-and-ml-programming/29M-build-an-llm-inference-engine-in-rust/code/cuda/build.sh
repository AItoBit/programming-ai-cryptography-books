#!/usr/bin/env bash
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
output="${1:?usage: build.sh EXECUTABLE}"
flags=()
if [[ -n "${CUDA_HOST_HEADERS:-}" ]]; then
    flags=(-isystem "$CUDA_HOST_HEADERS" -isystem "$CUDA_HOST_HEADERS/x86_64-linux-gnu")
fi
"${NVCC:-nvcc}" -std=c++17 -O2 "${flags[@]}" \
    -gencode arch=compute_80,code=sm_80 -gencode arch=compute_90,code=sm_90 \
    "$here/paged_attention.cu" -o "$output"
