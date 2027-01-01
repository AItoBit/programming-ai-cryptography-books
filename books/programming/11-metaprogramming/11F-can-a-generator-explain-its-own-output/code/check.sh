#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p data
rustc --version
node --version
mkdir "$work/npm"
cp code/package.json "$work/npm/"
if [[ -f code/package-lock.json ]]; then
  cp code/package-lock.json "$work/npm/"
  npm ci --ignore-scripts --no-audit --no-fund --prefix "$work/npm"
else
  npm install --ignore-scripts --no-audit --no-fund --prefix "$work/npm"
  cp "$work/npm/package-lock.json" code/package-lock.json
fi
"$work/npm/node_modules/.bin/tsc" --version
rustc -D warnings --edition=2021 -O code/spans.rs -o "$work/spans"
"$work/npm/node_modules/.bin/tsc" --target es2022 --module NodeNext --moduleResolution NodeNext --strict --types node \
  --typeRoots "$work/npm/node_modules/@types" --outDir "$work/js" code/spans.ts
python3 code/verify.py "$work/spans" "$work/js/spans.js" data "$work"
