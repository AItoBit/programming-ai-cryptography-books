#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p data
go version
python3 --version
python3 -m venv "$work/venv"
"$work/venv/bin/pip" install --disable-pip-version-check Pillow==13.0.0
"$work/venv/bin/python" -c "from PIL import __version__; print('Pillow',__version__)"
go build -trimpath -o "$work/metadata" code/metadata.go
go build -trimpath -race -o "$work/raced" code/metadata.go
"$work/venv/bin/python" code/verify.py "$work/metadata" "$work/raced" code "$work/images" data
