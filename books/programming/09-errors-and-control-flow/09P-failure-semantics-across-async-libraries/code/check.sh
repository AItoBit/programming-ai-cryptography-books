#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python3 --version
node --version
kotlinc -version 2>&1
java -version 2>&1
jar="$work/kotlinx-coroutines-core-jvm-1.10.2.jar"
curl -fsSL --retry 3 https://repo.maven.apache.org/maven2/org/jetbrains/kotlinx/kotlinx-coroutines-core-jvm/1.10.2/kotlinx-coroutines-core-jvm-1.10.2.jar -o "$jar"
kotlinc -Werror -jvm-target 21 -classpath "$jar" code/Replay.kt -include-runtime -d "$work/replay.jar"
for runtime in python node kotlin; do
  for repeat in 1 2 3; do
    case "$runtime" in
      python) timeout 20 python3 code/replay.py data/schedules.txt ;;
      node) timeout 20 node code/replay.mjs data/schedules.txt ;;
      kotlin) timeout 20 java -cp "$work/replay.jar:$jar" ReplayKt data/schedules.txt ;;
    esac > "$work/$runtime-$repeat.csv"
    cmp "$work/$runtime-$repeat.csv" "data/expected-$runtime.csv"
  done
  cp "$work/$runtime-3.csv" "data/observed-$runtime.csv"
  printf '%s: seven schedules passed in three fresh processes\n' "$runtime"
done
