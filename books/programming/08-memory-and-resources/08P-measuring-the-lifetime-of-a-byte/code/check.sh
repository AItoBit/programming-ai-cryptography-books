#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
java -version 2>&1
javac -version
go version
rustc --version
python3 --version
ldd --version | sed -n '1p'
lscpu | awk '/^Model name:/ || /^Architecture:/ {print}'
javac --release 21 -Werror -Xlint:all -d "$work" code/Lifetime.java
go build -trimpath -o "$work/lifetime-go" code/lifetime.go
rustc --edition=2021 -D warnings -O code/lifetime.rs -o "$work/lifetime-rust"
python3 code/measure.py "$work" data
