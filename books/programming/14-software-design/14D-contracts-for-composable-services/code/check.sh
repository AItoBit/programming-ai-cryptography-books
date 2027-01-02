#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
go version
java -version 2>&1
python3 --version
mkdir -p ../evidence
GOTOOLCHAIN=local go build -trimpath -o "$tmp/workflow" workflow.go
python3 lab.py "$tmp/workflow"
