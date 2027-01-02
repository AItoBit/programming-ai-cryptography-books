#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
rustup toolchain install 1.85.1 --profile minimal
rustup run 1.85.1 rustc --version
node --version
python3 --version
rustup run 1.85.1 rustc --edition=2021 -D warnings "$root/code/config.rs" -o "$tmp/config"
cp "$root/code/config.ts" "$tmp/"
(cd "$tmp" && npm install --ignore-scripts --no-audit --no-fund --save-exact typescript@5.8.3 @types/node@22.15.3 undici-types@6.21.0)
(cd "$tmp" && node node_modules/typescript/bin/tsc --version &&
  node node_modules/typescript/bin/tsc --strict --target ES2022 --module node16 --outDir js config.ts)
cp "$tmp/package-lock.json" "$root/evidence/npm-lock.json"
python3 "$root/code/check.py" "$tmp/config" "$tmp/js/config.js"
