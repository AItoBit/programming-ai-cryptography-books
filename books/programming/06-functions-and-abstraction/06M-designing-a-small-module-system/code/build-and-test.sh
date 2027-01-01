#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
ocamlc_cmd="${OCAMLC:-ocamlc}"
ocamlrun_cmd="${OCAMLRUN:-ocamlrun}"
poly_cmd="${POLY:-poly}"
cp geometry.mli geometry.ml client.ml invalid.ml "$out"
(cd "$out" && "$ocamlc_cmd" -o geo geometry.mli geometry.ml client.ml)
"$ocamlc_cmd" -version
"$poly_cmd" -v
python3 --version
python3 check.py "$ocamlrun_cmd $out/geo" "$poly_cmd --script client.sml"
if (cd "$out" && "$ocamlc_cmd" -c invalid.ml > "$out/ocaml.txt" 2>&1); then
    echo "OCaml compiled a representation leak" >&2
    exit 1
fi
if "$poly_cmd" --script invalid.sml > "$out/sml.txt" 2>&1; then
    echo "Standard ML compiled a representation leak" >&2
    exit 1
fi
rg 'expected of type Geometry.Corners.t' "$out/ocaml.txt"
rg 'Type error in function application' "$out/sml.txt"
