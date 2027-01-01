#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p data
go version
python3 --version
go build -trimpath -o "$work/schedule" code/scheduler.go
python3 code/fixtures.py "$work/schedule" "$work" data
