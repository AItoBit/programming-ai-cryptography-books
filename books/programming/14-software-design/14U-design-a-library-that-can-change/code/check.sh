#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
java -version 2>&1
javac -version
node --version
tsc --version
mkdir -p ../evidence "$tmp/java" "$tmp/ts"
javac -d "$tmp/java" BookingLab.java
tsc --strict --target ES2022 --module Node16 --moduleResolution node16 \
    --typeRoots "$NODE_TYPES" --outDir "$tmp/ts" booking.ts
python3 lab.py "$tmp"
