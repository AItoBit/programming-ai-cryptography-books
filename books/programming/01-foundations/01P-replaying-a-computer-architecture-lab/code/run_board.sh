#!/usr/bin/env bash
# Execute existing Linux RV64 binaries on a physical board under an authorized account.
set -euo pipefail
test "$(uname -m)" = riscv64
: "${BOARD_ID:?Set BOARD_ID to the actual physical board model and revision}"
normal=$1
out=$2
counter=${3:-}
mkdir "$out"
(
  printf '%s\n' "$BOARD_ID"
  uname -a
  if test -r /proc/device-tree/model; then tr '\000' '\n' < /proc/device-tree/model; fi
  cat /proc/cpuinfo
) > "$out/board.txt"
for id in 0 1 2; do
  elf="$normal/case-$id.elf"
  sha256sum "$elf" >> "$out/binaries.sha256"
  "$elf" > "$out/case-$id.bin"
  if [[ -n "$counter" ]]; then
    instrumented="$counter/case-$id.elf"
    sha256sum "$instrumented" >> "$out/binaries.sha256"
    if ! "$instrumented" > "$out/case-$id.counters.bin" 2> "$out/case-$id.counters.log"; then
      printf '%s\n' 'Board could not supply user-mode CSR counter sample.' >> "$out/case-$id.counters.log"
    fi
  fi
done
