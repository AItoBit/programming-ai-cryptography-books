#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$root/evidence"
venv=$(mktemp -d)
trap 'rm -rf "$venv"' EXIT
python3 -m venv "$venv"
p="$venv/bin/python"
"$p" -m pip install --disable-pip-version-check 'torch==2.7.1+cpu' --index-url https://download.pytorch.org/whl/cpu
"$p" -m pip install --disable-pip-version-check 'numpy==2.3.5' 'triton==3.3.1'
"$p" -V
"$p" -m pip freeze > "$root/evidence/requirements-cpu.txt"
"$p" -B "$root/code/study.py" geometry
"$p" -B "$root/code/study.py" compile | tee "$root/evidence/offline.log"
TRITON_INTERPRET=1 "$p" -B "$root/code/study.py" interpreter "$root/evidence/interpreter.csv"
if "$p" -B "$root/code/study.py" report "$root/evidence/interpreter.csv" > "$root/evidence/report-negative.log" 2>&1; then
  exit 1
fi
grep -F 'refuses interpreter or simulated traces' "$root/evidence/report-negative.log"
printf 'Device launches in hosted CI: 0.\n'
