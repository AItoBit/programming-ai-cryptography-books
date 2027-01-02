#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$root/evidence"
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
python3 -m venv "$dir"
"$dir/bin/pip" install --disable-pip-version-check 'numpy==2.3.5' 'apache-tvm==0.27.0.post1' 'apache-tvm-ffi==0.1.16' 'ml_dtypes==0.7.0' 'typing_extensions==4.16.0'
"$dir/bin/python" -V
"$dir/bin/pip" freeze > "$root/evidence/dependencies.txt"
lscpu > "$root/evidence/cpu.txt"
"$dir/bin/python" -B "$root/code/search.py"
