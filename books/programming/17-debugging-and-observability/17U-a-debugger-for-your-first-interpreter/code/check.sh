#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$root/evidence"
python3 --version
python3 "$root/code/test_debugger.py" 2>&1
python3 "$root/code/debugger.py" 3 > "$root/evidence/normal.jsonl"
python3 "$root/code/debugger.py" 3 --skip-caller > "$root/evidence/fault.jsonl"
