# 03M · Parsing Code While People Type

Page 7 and languages.json specify Rust and Tree-sitter. The editor core accepts one UTF-8 edit per input line and verifies each incremental tree against a separate fresh parse. The Python standard-library script in code/ independently checks the CSV coordinates and is additional test tooling. Lean models byte-coordinate operations.

```bash
# From this volume's directory.
(cd code && cargo test --locked)
(cd code && cargo run --locked --quiet < ../data/keystrokes.txt > /tmp/03M-replay.csv)
cmp /tmp/03M-replay.csv data/replay.csv
python3 code/check.py data/keystrokes.txt /tmp/03M-replay.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Rust 1.85.1, Tree-sitter 0.25.10, tree-sitter-json 0.24.8 and tree-sitter-language 0.1.5 are recorded in code/ and its lockfile. Build with the system C compiler. The independent replay checker used CPython 3.12.16. Lean 4.19.0 and Verso v4.19.0-patch1 are pinned through the Lean toolchain and manifest. The PDF exporter used ReportLab 4.4.10 and the text comparison requires pdftotext.

The replay records 338 comparisons, with 309 error-containing trees and 29 without errors. Each row is one executed edit. The negative CLI accepts one initial insertion and rejects a deletion at an invalid byte boundary. The results and the Lean audit are in evidence/. The editor loop was verified on the CPU. The corpus supports a differential claim for the recorded JSON edits. The Lean theorems cover the byte model and do not prove incremental parsing generally.

