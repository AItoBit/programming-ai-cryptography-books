#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export DOTNET_CLI_HOME="$work/dotnet-home" DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_NOLOGO=1 DOTNET_GENERATE_ASPNET_CERTIFICATE=false
javac=${JAVAC:-javac}
java=${JAVA:-java}
dotnet=${DOTNET:-dotnet}
"$javac" -version
"$java" -version
"$javac" --release 21 -Xlint:all -Werror -d "$work/java" java/Editor.java
(cd csharp && "$dotnet" --version && "$dotnet" build --artifacts-path "$work/csharp" -c Release -nologo)
python3 verify.py --java "$java -cp $work/java Editor" --csharp "$dotnet $work/csharp/bin/Editor/release/Editor.dll"
