#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
mkdir -p "$root/evidence"
base=https://github.com/open-policy-agent/opa/releases/download/v1.4.2
asset=opa_linux_amd64_static
curl -fsSL --retry 3 "$base/$asset" -o "$build/$asset"
curl -fsSL --retry 3 "$base/$asset.sha256" -o "$build/$asset.sha256"
expected=$(awk 'NR==1 {print $1}' "$build/$asset.sha256")
printf '%s  %s\n' "$expected" "$build/$asset" | sha256sum -c -
printf '%s  %s\n' "$expected" "$asset" > "$root/evidence/opa.sha256"
chmod +x "$build/$asset"
export OPA_BINARY="$build/$asset"
"$OPA_BINARY" version
go version
"$OPA_BINARY" check --strict "$root/policy"
"$OPA_BINARY" test -v "$root/policy"
(cd "$root/code" && go test -race -count=1 -v ./... && go build -o "$build/docservice" .)
printf '%s\n' '{"id":"private","action":"read"}' '{"id":"public","action":"read"}' |
  "$build/docservice" -opa "$OPA_BINARY" -policy "$root/policy/documents.rego" \
  -actor bob -role viewer > "$root/evidence/demo.jsonl"
diff -u "$root/data/viewer-expected.jsonl" "$root/evidence/demo.jsonl"
