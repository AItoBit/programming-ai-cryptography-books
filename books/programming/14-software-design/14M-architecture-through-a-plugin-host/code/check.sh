#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export CARGO_TARGET_DIR="$tmp"
export CARGO_RESOLVER_INCOMPATIBLE_RUST_VERSIONS=fallback
rustc --version
cargo --version
python3 --version
mkdir -p ../evidence
if [ -f Cargo.lock ]; then cargo build --locked; else cargo build; fi
python3 lab.py "$CARGO_TARGET_DIR/debug/renderer-lab"
