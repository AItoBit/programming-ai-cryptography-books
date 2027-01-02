#!/usr/bin/env bash
set -euo pipefail
src=$1
out=$2
n=$3
rocq --version | tee "$out/rocq-version.txt" >&2
checker=$(command -v rocqchk || command -v coqchk) || {
  printf 'No Rocq object checker in PATH: %s\n' "$PATH" >&2
  ls -l "$(dirname "$(command -v rocq)")" >&2
  exit 1
}
printf '%s\n' "$(basename "$checker")" > "$out/rocq-checker.txt"
cp "$src/"*.v "$out/"
cd "$out"
for ((i=0; i<=n; i++)); do
  for module in Fold Compile Store; do
    begin=$(date +%s%N)
    rocq compile -Q . Audit "$module.v" > "rocq-$module.log" 2>&1 || {
      cat "rocq-$module.log"
      exit 1
    }
    finish=$(date +%s%N)
    if ((i)); then printf 'rocq,elaboration,%s,%d,%d\n' "$module" "$i" "$((finish-begin))"; fi
    begin=$(date +%s%N)
    "$checker" -silent -Q . Audit "Audit.$module" > "rocq-$module-check.log" 2>&1 || {
      cat "rocq-$module-check.log"
      exit 1
    }
    finish=$(date +%s%N)
    if ((i)); then printf 'rocq,object-recheck,%s,%d,%d\n' "$module" "$i" "$((finish-begin))"; fi
  done
done
