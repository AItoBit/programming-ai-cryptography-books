#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$root/evidence"
cd "$root/lean"
lean --version
lake build
lake env lean --run "$root/code/Main.lean" | tee "$root/evidence/examples.log"
