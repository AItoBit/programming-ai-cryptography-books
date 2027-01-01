# 03P · What a Parser Preserves

Page 7 and languages.json require OCaml, Rust and Racket. The implementations use, respectively, recursive descent, iterative stack reduction, and bottom-up interval charts. The Python 3.12.16 harness is supplementary. Lean 4.19.0 formalizes the grammatical derivations, interval invariants, diagnostic model and worked exercises.

Build and test from this volume's directory. The parser programs accept one or more paths, one report line per input file.

```bash
dir="$(pwd)"
output="$(mktemp -d)"
(cd "$output" && cp "$dir/code/parser.ml" . && ocamlc -o parser-ocaml parser.ml)
rustc --edition=2021 -D warnings code/parser.rs -o "$output/parser-rust"
python3 code/check.py data/fixtures.jsonl \
  --ocaml "$output/parser-ocaml" --rust "$output/parser-rust" \
  --racket racket code/parser.rkt --report "$output/observed.jsonl"
gzip -dc data/observed.jsonl.gz | cmp - "$output/observed.jsonl"
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

The run used OCaml 4.13.1, Rust 1.85.1 (edition 2021), Racket 8.16 CS, Lean 4.19.0 and Verso v4.19.0-patch1. All three parsers use only their standard libraries. ReportLab 4.4.10 and pdftotext are used for PDF generation and parity checks.

The golden corpus lists source bytes in hexadecimal and the complete expected line. Report intervals are half-open byte coordinates. The external checker verifies reference output and recovers input bytes from every reported interval. The compressed observation stream holds all 777 records. The mathematical proof audit is under evidence/. Measurements concern correctness cases. The model has no proof of refinement for the three external executables.

