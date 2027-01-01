#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cc --version | head -1
rustc --version
cc -std=c11 -O2 -Wall -Wextra -Werror code/arena.c -o "$work/c"
rustc --edition=2021 -D warnings -O code/arena.rs -o "$work/rust"
"$work/c" > "$work/c.csv"
"$work/rust" > "$work/rust.csv"
diff -u data/expected.txt "$work/c.csv"
diff -u data/expected.txt "$work/rust.csv"
cat "$work/c.csv"
