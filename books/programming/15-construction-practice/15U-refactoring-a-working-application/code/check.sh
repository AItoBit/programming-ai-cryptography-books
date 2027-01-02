#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p ../evidence
python3 --version
php --version | sed -n '1p'
php -l invoice.php
python3 lab.py
