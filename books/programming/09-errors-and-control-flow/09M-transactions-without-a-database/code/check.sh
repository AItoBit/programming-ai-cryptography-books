#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
rustc --version
dotnet --version
python3 --version
rustc -D warnings --edition=2021 -O code/rename.rs -o "$temp/rust-rename"
dotnet build code/BatchRename.csproj -c Release -o "$temp/dotnet" \
  -p:BaseIntermediateOutputPath="$temp/obj/" --nologo
python3 code/test_replay.py "$temp/rust-rename" "$temp/dotnet/BatchRename.dll"
