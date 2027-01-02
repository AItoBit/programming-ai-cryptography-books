#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
gradle=$(command -v gradle)
java -version 2>&1
"$gradle" --version
python3 --version
python3 "$root/code/lab.py" "$gradle" "$root/evidence"
