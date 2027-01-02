#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root/code"
mkdir -p "$root/evidence"
export GOTOOLCHAIN=local CGO_ENABLED=1
go version
go mod tidy 2>&1
go list -m all
go vet ./...
go run -mod=readonly . "$root/data/inventory.sql" "$root/evidence/spans.csv"
