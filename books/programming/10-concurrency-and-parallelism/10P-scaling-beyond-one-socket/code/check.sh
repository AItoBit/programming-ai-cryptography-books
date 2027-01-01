#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p data evidence
g++-13 --version | sed -n '1p'
Rscript --version
{
  lscpu
  lscpu -e=CPU,NODE,SOCKET,CORE
  numactl --hardware || printf 'numactl hardware query unavailable\n'
  taskset -pc $$
} > evidence/topology.log
cat evidence/topology.log | grep -E '^CPU\(s\):|^Socket\(s\):|^NUMA node\(s\):|^available:|affinity list'
g++-13 -std=c++20 -Wall -Wextra -Werror -O3 -fopenmp code/steal.cpp -o "$work/steal"
for p in close spread; do
  OMP_PLACES=cores OMP_PROC_BIND="$p" OMP_DYNAMIC=FALSE "$work/steal" "$p" > "data/$p.csv"
done
Rscript code/analyze.R data/close.csv data/spread.csv
