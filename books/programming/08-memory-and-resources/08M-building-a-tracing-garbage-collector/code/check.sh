#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cc --version | head -1
zig version
cc -std=c11 -O2 -Wall -Wextra -Werror code/{gc,vm}.c -o "$work/c"
zig build-exe -O ReleaseSafe -lc code/gc.zig -cflags -DZIG_DRIVER -- code/vm.c -femit-bin="$work/zig"
"$work/c" > "$work/c.txt"
"$work/zig" > "$work/zig.txt"
diff -u "$work/c.txt" "$work/zig.txt"
cat "$work/c.txt"
cpu=$(python3 -c 'import os; print(min(os.sched_getaffinity(0)))')
printf 'Pinned logical CPU %s\n' "$cpu"
lscpu | grep -E '^Model name:'
mkdir -p data
MEASURE=1 taskset -c "$cpu" "$work/c" > data/c-pauses.csv
MEASURE=1 taskset -c "$cpu" "$work/zig" > data/zig-pauses.csv
python3 code/plot.py
