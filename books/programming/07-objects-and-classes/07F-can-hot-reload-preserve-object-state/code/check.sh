#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
d=${DART:-dart}
g=${GST:-gst}
opts=(--no-user-files -q)
if [[ -n ${GST_IMAGE:-} ]]; then opts+=(-I "$GST_IMAGE"); fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export DART_SUPPRESS_ANALYTICS=true
"$d" --version
"$g" --version | head -1
"$d" analyze code/editor.dart
"$d" run code/editor.dart > "$work/dart-jit.csv"
"$d" compile exe code/editor.dart -o "$work/editor-exe"
"$work/editor-exe" > "$work/dart-aot.csv"
"$g" "${opts[@]}" code/editor.st > "$work/smalltalk.csv" 2> "$work/smalltalk.err"
test ! -s "$work/smalltalk.err"
for corpus in dart-jit dart-aot smalltalk; do
    diff -u data/expected.csv "$work/$corpus.csv"
done
cat "$work/smalltalk.csv"
printf '%s\n' 'Identical receipts in Dart JIT, Dart AOT and GNU Smalltalk, including seven unchanged rejection states.'
