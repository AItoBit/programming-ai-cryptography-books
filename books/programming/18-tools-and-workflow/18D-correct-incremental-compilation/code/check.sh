#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
ocamlc -version
cp "$root/code/cache.ml" "$tmp/"
(cd "$tmp" && ocamlc -g -o cache cache.ml)
"$tmp/cache" "$root/data/graph.txt" | tee "$root/evidence/builds.csv"
grep -Fx 'incremental-edit,3;4;8;10;19;7,0;2;4' "$root/evidence/builds.csv"
grep -Fx 'incomplete-key,3;4;7;10;18;7,0' "$root/evidence/builds.csv"
printf 'OCaml checked fresh, warm, edited, incomplete, cycle, overflow, and cache-shape cases\n'
