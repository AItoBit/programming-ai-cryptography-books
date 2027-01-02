#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1
export LC_ALL=C
python3 --version
Rscript --version 2>&1
python3 -m unittest discover -s code -p 'test_*.py' -v 2>&1
python3 code/study.py data
Rscript --vanilla code/study.R
