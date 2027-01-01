#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export LC_ALL=C.UTF-8
python3 --version
go version
ruby --version
lua5.4 -v
bash --version | sed -n '1p'
GOTOOLCHAIN=local go build -trimpath -o "$tmp/atlas" atlas.go
mkdir -p ../evidence
python3 compare.py "$tmp/atlas"
