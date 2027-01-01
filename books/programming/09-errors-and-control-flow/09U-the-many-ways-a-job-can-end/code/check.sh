#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
go version
kotlinc -version 2>&1
java -version 2>&1
go test -v code/importer.go code/importer_test.go
go build -trimpath -o "$work/GoImporter" code/importer.go
kotlinc -Werror -jvm-target 21 code/Importer.kt code/ImporterTest.kt -include-runtime -d "$work/KotlinImporter.jar"
java -cp "$work/KotlinImporter.jar" ImporterTestKt
printf '7\r\n03\n999999' > "$work/source"
"$work/GoImporter" "$work/source" "$work/go.out"
java -cp "$work/KotlinImporter.jar" ImporterKt "$work/source" "$work/kotlin.out"
cmp "$work/go.out" "$work/kotlin.out"
cmp "$work/go.out" data/expected.txt
printf 'Both command-line entry points match the committed output fixture.\n'
