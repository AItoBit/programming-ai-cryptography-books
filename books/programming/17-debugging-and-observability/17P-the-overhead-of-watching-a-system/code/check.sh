#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
rustc --version
javac -version 2>&1
java -version 2>&1
go version
python3 --version
rustc --edition=2021 -D warnings -C opt-level=3 "$root/code/bench.rs" -o "$tmp/rust-bench"
javac --release 17 -Xlint:all -Werror -d "$tmp" "$root/code/Bench.java"
go build -trimpath -o "$tmp/go-bench" "$root/code/bench.go"
python3 "$root/code/collect.py" "$tmp" "$root/evidence"
