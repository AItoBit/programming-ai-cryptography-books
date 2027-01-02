#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/java" ../evidence
java -version 2>&1
go version
python3 --version
python3 -c 'import sqlite3; print("fixture SQLite",sqlite3.sqlite_version)'
uname -sm
lscpu | sed -n '/Model name:/p'
javac -d "$tmp/java" java/*.java
GOTOOLCHAIN=local go build -trimpath -o "$tmp/price" go/price.go
timeout 120 python3 lab.py "$tmp"
