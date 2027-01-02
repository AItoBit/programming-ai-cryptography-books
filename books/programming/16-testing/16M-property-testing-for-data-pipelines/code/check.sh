#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence" "$tmp/classes"
gson=/usr/share/java/gson.jar
scala_library=/usr/share/java/scala-library.jar
/usr/bin/ghc --numeric-version
/usr/bin/ghc-pkg field aeson version
/usr/bin/scalac -version
java -version
dpkg-query -W libgoogle-gson-java
python3 --version
/usr/bin/ghc -Wall -Werror -O1 -package aeson -outputdir "$tmp" \
    "$root/code/Main.hs" -o "$tmp/pipeline"
/usr/bin/scalac -classpath "$gson" -d "$tmp/classes" "$root/code/Pipeline.scala"
python3 "$root/code/lab.py" "$tmp/pipeline" "$tmp/classes:$gson:$scala_library" \
    "$root/data/cases.json" "$root/evidence/results.json"
