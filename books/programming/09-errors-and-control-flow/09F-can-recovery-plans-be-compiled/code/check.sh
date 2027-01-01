#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
java -version 2>&1
curl -fsSL --retry 3 https://repo.maven.apache.org/maven2/org/virtuslab/scala-cli/cliBootstrapped/1.9.1/cliBootstrapped-1.9.1.jar -o "$work/scala.jar"
curl -fsSL --retry 3 https://github.com/tlaplus/tlaplus/releases/download/v1.8.0/tla2tools.jar -o "$work/tla2tools.jar"
export COURSIER_REPOSITORIES=https://repo.maven.apache.org/maven2
cp code/Planner.scala "$work/"
java -jar "$work/scala.jar" version
java -jar "$work/scala.jar" run "$work/Planner.scala" --server=false -- data/workflows.txt > data/observed.csv
python3 code/verify.py data/observed.csv
cp code/Recovery.tla code/*.cfg "$work/"
repo=$PWD
(
  cd "$work"
  java -cp tla2tools.jar tlc2.TLC -workers 1 -config Generated.cfg Recovery.tla > "$repo/evidence/tlc-generated.log" 2>&1
  grep -E 'Model checking completed|distinct states' "$repo/evidence/tlc-generated.log"
  set +e
  java -cp tla2tools.jar tlc2.TLC -workers 1 -config Manual.cfg Recovery.tla > "$repo/evidence/tlc-manual.log" 2>&1
  result=$?
  set -e
  test "$result" -ne 0
  grep 'Invariant Clean is violated' "$repo/evidence/tlc-manual.log"
  grep '"audit"' "$repo/evidence/tlc-manual.log" >/dev/null
)
