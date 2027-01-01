#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p data evidence
racket --version
sbcl --version
racket code/pipeline.rkt > data/racket.csv 2> evidence/racket-expansion.log || { cat evidence/racket-expansion.log >&2; exit 1; }
sbcl --noinform --script code/pipeline.lisp > data/common-lisp.csv 2> evidence/common-lisp-expansion.log || { cat evidence/common-lisp-expansion.log >&2; exit 1; }
cmp data/racket.csv data/common-lisp.csv
python3 - <<'PY'
from pathlib import Path
rows=[f"{i},{900+5*i},{100+i},{700+i},1" for i in range(64)]
rows+=["negative,102,4,100"]
assert Path("data/racket.csv").read_text().splitlines()==rows
PY
echo "64 adversarial caller environments plus identity, nesting and capture control matched."
