#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence" "$tmp/classes" "$tmp/generated"
java -version 2>&1
javac -version
javac --release 17 -Xlint:all -Werror -d "$tmp/classes" "$root/code/"*.java
java -cp "$tmp/classes" Extract "$root/data/regions.tsv" "$tmp/generated" \
  | tee "$root/evidence/regions.csv"
java -cp "$tmp/classes" ExerciseSolutions
cp "$tmp/generated/trace/"*.java "$root/evidence/"
