#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
python3 --version
ldc2 --version
nim --version
crystal --version
mkdir -p ../evidence
python3 lab.py
