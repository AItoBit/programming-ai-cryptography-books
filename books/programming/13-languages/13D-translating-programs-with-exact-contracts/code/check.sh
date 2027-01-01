#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ocamlopt -version
rustc --version
python3 --version
mkdir -p ../evidence
cp source.ml "$tmp/"
(cd "$tmp" && ocamlopt -o source source.ml)
rustc --edition=2024 -D warnings target.rs -o "$tmp/target"
python3 correspond.py "$tmp"
