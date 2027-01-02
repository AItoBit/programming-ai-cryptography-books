#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1 LC_ALL=C
git --version
/usr/bin/python3 --version
sqlite3 --version
/usr/bin/python3 -m unittest discover -s code -v 2>&1
/usr/bin/python3 code/inventory.py data
sqlite3 < code/review.sql | tee data/totals.csv
schema=$(mktemp)
trap 'rm -f "$schema"' EXIT
curl -fsSL --retry 2 'https://raw.githubusercontent.com/spdx/spdx-spec/aadf3b0b8dbbabdb4d880b0fc714255fea436ff7/schemas/spdx-schema.json' -o "$schema"
test "$(git hash-object "$schema")" = ee61e6686e885f8139c132647fd0b4f483b8fb81
/usr/bin/python3 - "$schema" <<'PY'
from importlib.metadata import version
import json
import jsonschema
from pathlib import Path
import sys
schema = json.loads(Path(sys.argv[1]).read_text())
doc = json.loads(Path("data/bom.spdx.json").read_text())
jsonschema.Draft7Validator(schema).validate(doc)
print("jsonschema", version("jsonschema"), "validated the pinned official SPDX 2.3 schema")
assert len(doc["packages"]) == 7
assert sum(p["licenseDeclared"] == "NOASSERTION" for p in doc["packages"]) == 4
PY
