#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python3 --version
lua -v
export PYTHONDONTWRITEBYTECODE=1
mkdir -p data
python3 code/generate.py data/schema.txt "$work/one"
python3 code/generate.py data/schema.txt "$work/two"
diff -ru "$work/one" "$work/two"
if [[ -d code/generated ]]; then diff -ru code/generated "$work/one"
else cp -r "$work/one" code/generated
fi
for spec in "Cycle value:Cycle" "Bad value:nat value:text" "A0 bad-name:nat"; do
  printf '%s\n' "$spec" > "$work/bad"
  if python3 code/generate.py "$work/bad" "$work/failure" >"$work/error" 2>&1; then
    echo "accepted malformed schema"
    exit 1
  fi
  test ! -e "$work/failure"
done
PYTHONPATH="code/generated:code" python3 code/test.py > data/python.csv
LUA_PATH='code/generated/?.lua;code/?.lua;;' lua code/test.lua > data/lua.csv
cmp data/python.csv data/lua.csv
sha256sum code/generated/codec.{py,lua}
echo "128 independently encoded nested records matched byte for byte; two builds were identical."
echo "Nine invalid record or wire cases per runtime and three invalid schemas rejected."
