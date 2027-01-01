#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p data
g++-13 --version | sed -n '1p'
echo | g++-13 -fopenmp -dM -E -x c++ - | grep _OPENMP
python3 --version
lscpu | awk '/^Architecture:|^CPU\(s\):|^Model name:|^Thread\(s\) per core:|^Core\(s\) per socket:|^Socket\(s\):/ {print}'
taskset -pc $$
g++-13 -std=c++20 -Wall -Wextra -Werror -pedantic -O3 -fopenmp code/bfs.cpp -o "$work/bfs"
OMP_DYNAMIC=FALSE OMP_PROC_BIND=close OMP_PLACES=cores "$work/bfs" > data/levels.csv
python3 code/analyze.py data/levels.csv data/summary.csv
