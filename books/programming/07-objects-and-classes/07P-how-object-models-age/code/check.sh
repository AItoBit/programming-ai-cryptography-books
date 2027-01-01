#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 code/check.py --java "${JAVA:-java}" --javac "${JAVAC:-javac}" \
    --ruby "${RUBY:-ruby --disable-gems}" --php "${PHP:-php -n}" --output "${1:-data/observed}"
