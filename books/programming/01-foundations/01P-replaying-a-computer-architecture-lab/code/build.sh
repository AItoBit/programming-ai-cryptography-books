#!/usr/bin/env bash
set -euo pipefail
prefix=${RISCV_PREFIX:-riscv64-linux-gnu-}
out=$1
mode=${2:-normal}
mkdir -p "$out"
flags=(-march=rv64i -mabi=lp64)
if [[ "$mode" == "counters" ]]; then
  flags=(-march=rv64i_zicsr_zicntr -mabi=lp64 --defsym BOARD_COUNTERS=1)
elif [[ "$mode" != "normal" ]]; then
  exit 2
fi
code=$(dirname "$0")
for id in 0 1 2; do
  "${prefix}as" "${flags[@]}" --defsym "CASE=$id" "$code/corpus.S" -o "$out/case-$id.o"
  "${prefix}ld" --no-relax -m elf64lriscv -nostdlib --build-id=none "$out/case-$id.o" -o "$out/case-$id.elf"
  "${prefix}nm" "$out/case-$id.elf" > "$out/case-$id.nm"
done
