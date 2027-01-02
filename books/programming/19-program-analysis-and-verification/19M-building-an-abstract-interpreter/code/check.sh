#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
ocamlc -version
python3 --version
cp "$root/code/ocaml/interval.ml" "$build/"
cd "$build"
ocamlc -o interval interval.ml
python3 "$root/code/check.py" "$build/interval"
