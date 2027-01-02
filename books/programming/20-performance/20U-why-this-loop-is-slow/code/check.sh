#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$root/evidence"
gcc --version | head -1
/usr/bin/python3 --version
lscpu > "$root/evidence/cpu.txt"
gcc -std=c11 -O3 -Wall -Wextra -Werror "$root/code/traverse.c" -o "$scratch/traverse"
gcc -std=c11 -O1 -fsanitize=undefined,bounds -fno-sanitize-recover=all \
  -Wall -Wextra -Werror "$root/code/traverse.c" -o "$scratch/traverse-sanitized"
"$scratch/traverse-sanitized" 33 35 > "$root/evidence/ubsan.csv"
gcc -std=c11 -O3 -Wall -Wextra -Werror -DTILE=2 "$root/code/traverse.c" -o "$scratch/traverse-small"
/usr/bin/python3 "$root/code/measure.py" "$scratch/traverse" "$scratch/traverse-small"
test -s "$root/evidence/traversal.png"
