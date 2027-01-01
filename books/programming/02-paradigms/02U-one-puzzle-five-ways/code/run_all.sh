#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
input="$here/data/calendars.csv"
input=$(realpath "$input")
out=$(mktemp -d)
trap 'rm -rf -- "$out"' EXIT
cd "$here"
"${GHC:-ghc}" -O2 -Wall -Werror -outputdir "$out" code/Solver.hs -o "$out/hs"
python3 -B code/solver.py "$input" > "$out/python"
"$out/hs" "$input" > "$out/haskell"
node code/solver.mjs "$input" > "$out/javascript"
"${SCHEME:-chezscheme}" --script code/solver.ss "$input" > "$out/scheme"
TIMETABLE_CASES="$input" "${PROLOG:-gprolog}" --consult-file code/solver.pl > "$out/prolog.raw"
sed -n 's/^ROW,//p' "$out/prolog.raw" > "$out/prolog"
(cd lean && lake build)
lean/.lake/build/bin/timetable "$input" > "$out/lean"
for solver in haskell javascript scheme prolog lean; do cmp "$out/python" "$out/$solver"; done
python3 -B code/check.py "$input" "$out/python" "$out/haskell" "$out/javascript" "$out/scheme" "$out/prolog" "$out/lean"
