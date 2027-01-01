#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
mkdir -p data/generated
opam switch show
ocamlc -version
python3 --version
if command -v metaocaml >/dev/null 2>&1; then
  metaocaml -noinit code/staged.ml "$PWD/data/generated"
else
  ocaml -noinit metalib.cma code/staged.ml "$PWD/data/generated"
fi
python3 code/inspect.py data/generated "$temp"
