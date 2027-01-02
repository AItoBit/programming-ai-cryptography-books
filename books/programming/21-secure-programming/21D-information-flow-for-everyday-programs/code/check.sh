#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
ocamlc -version
cp "$root/code/flow.ml" "$work/"
cd "$work"
ocamlc -w +a-70 -warn-error +a-70 flow.ml -o flow
./flow
