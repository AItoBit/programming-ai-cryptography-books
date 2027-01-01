# 03F · Can Specifications Generate Debuggers?

Page 7 and languages.json specify Redex, Racket and TypeScript. Named Redex reductions drive a Racket trace adapter. A separately written TypeScript checker validates each complete event, mapped source, counter and final answer. Python only generates the deterministic corpus. Lean formalizes source membership and semantic preservation in the finite counter-language model.

```bash
out="$(mktemp -d)"
python3 code/fixture.py > "$out/programs.json"
cmp "$out/programs.json" data/programs.json
raco test code/debugger.rkt
racket code/debugger.rkt < data/programs.json > "$out/traces.json"
tsc --strict --target ES2022 --module commonjs --outDir "$out" code/replay.ts
node "$out/replay.js" data/programs.json "$out/traces.json"
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Tested with Racket 8.16 CS, redex-lib 1.21 (commit 1becfbac857a2306c800d2f87bf64c2414d3ff9a), TypeScript 5.8.3, Node 24.24.0 and Python 3.12.16. The Lean project uses Lean 4.19.0 and the book is built with Verso v4.19.0-patch1. ReportLab 4.4.10 and pdftotext generate and compare the PDF. See evidence/ for observed scope and the axiom audit. The TypeScript checker expects the documented generated JSON and a bounded ASCII source; it is not an input validator for arbitrarily large untrusted traces.

