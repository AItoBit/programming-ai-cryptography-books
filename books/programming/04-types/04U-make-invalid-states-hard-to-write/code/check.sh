#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
rustc --version
dotnet --version
dotnet fsi --version
rustc --edition=2021 -D warnings --crate-type=lib --crate-name=lending code/lending.rs -o "$out/liblending.rlib"
rustc --edition=2021 -D warnings code/scenario.rs --extern "lending=$out/liblending.rlib" -o "$out/scenario"
"$out/scenario" data/calendar.csv > "$out/rust.txt"
dotnet fsi --exec code/run.fsx data/calendar.csv > "$out/fsharp.txt"
diff -u "$out/rust.txt" "$out/fsharp.txt"
cat "$out/rust.txt"
for case in available twice; do
  if rustc --edition=2021 "code/negative/$case.rs" --extern "lending=$out/liblending.rlib" -o "$out/bad" > "$out/rs-$case.txt" 2>&1; then
    echo "Rust accepted $case" >&2; exit 1
  fi
  if dotnet fsi --exec "code/negative/$case.fsx" > "$out/fs-$case.txt" 2>&1; then
    echo "F# accepted $case" >&2; exit 1
  fi
  grep -m1 'error\[E0599\]' "$out/rs-$case.txt" | sed "s/^/$case Rust: /"
  grep -m1 'error FS0001' "$out/fs-$case.txt" | sed "s/^.*error/$case F#: error/"
done
