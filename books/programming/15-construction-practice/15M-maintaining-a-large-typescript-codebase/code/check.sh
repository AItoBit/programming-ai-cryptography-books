#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
volume=$(cd .. && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp package.json migrate.ts review-rule.cjs "$tmp/"
if [ -f package-lock.json ]; then cp package-lock.json "$tmp/"; fi
cd "$tmp"
node --version
npm --version
if [ -f package-lock.json ]; then npm ci --no-audit --no-fund; else npm install --no-audit --no-fund; fi
./node_modules/.bin/tsc --version
./node_modules/.bin/eslint --version
./node_modules/.bin/tsc --strict --target ES2022 --module Node16 --moduleResolution Node16 --outDir out migrate.ts
node out/migrate.js "$volume" "$tmp"
cp package-lock.json "$volume/code/package-lock.json"
