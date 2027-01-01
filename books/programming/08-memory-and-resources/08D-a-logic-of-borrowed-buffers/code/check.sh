#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
rustc --version
rustc --edition=2021 -D warnings -O code/borrow.rs -o "$work/borrow"
"$work/borrow"
