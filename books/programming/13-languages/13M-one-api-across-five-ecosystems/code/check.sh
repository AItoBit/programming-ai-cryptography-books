#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export DOTNET_NOLOGO=1 DOTNET_CLI_TELEMETRY_OPTOUT=1
java -version 2>&1
kotlinc -version 2>&1
swiftc --version
dotnet --version
dart --version
node --version
tsc --version
dpkg-query -W tzdata
mkdir -p ../evidence "$tmp/js"
kotlinc Main.kt -include-runtime -d "$tmp/kotlin.jar"
swiftc -parse-as-library Calendar.swift -o "$tmp/swift-client"
cp -R dotnet dart "$tmp/"
dotnet build "$tmp/dotnet/Calendar.csproj" -c Release -o "$tmp/net" -v quiet
mv "$tmp/dotnet" "$tmp/dotnet-project"
mv "$tmp/net" "$tmp/dotnet"
(cd "$tmp/dart" && dart pub get && dart compile exe calendar.dart -o "$tmp/dart-client")
cp "$tmp/dart/pubspec.lock" dart/pubspec.lock
tsc --strict --target ES2022 --outDir "$tmp/js" calendar.ts
python3 lab.py "$tmp"
