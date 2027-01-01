#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
"${RUSTC:-rustc}" --version
"${RUSTC:-rustc}" --edition=2021 -D warnings bound.rs -o "$temp/rust"
"${CXX:-g++}" -dumpfullversion
"${CXX:-g++}" -std=c++20 -Wall -Wextra -Werror bound.cpp -o "$temp/cpp"
"${SWIFTC:-swiftc}" --version
"${SWIFTC:-swiftc}" -warnings-as-errors bound.swift -o "$temp/swift"
for lang in rust cpp swift; do
  result=$("$temp/$lang")
  test "$result" = 24572000000
  printf '%s verified %s\n' "$lang" "$result"
done
