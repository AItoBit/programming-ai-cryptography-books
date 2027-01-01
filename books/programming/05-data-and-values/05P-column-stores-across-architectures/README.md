# 05P · Column Stores Across Architectures

Page 9 and languages.json require C++, Rust and SQL. C++ and Rust implement explicit row and projected column buffers. SQLite executes the queries in code/queries.sql through the supplemental Python standard-library harness.

```bash
CXX=c++ RUSTC=rustc python3 code/run.py /tmp/05p-observed
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

The two hosted runs executed on actual x86-64 and AArch64 hardware in GitHub Actions run 53155643490, at revision 56e134e146f2d3dba0d8a4596c67dc932fe8d5b1. Each run retained 720 checked native and 180 checked SQLite observations. The hosted outputs are in data/hosted-x86_64 and data/hosted-aarch64. The separate local x86-64 run used a different compiler stack and is recorded in data/x86_64. The archived workflow under code/ is the exact text used on the experimental branch. It is not activated on main.

Hosted runs used GCC 13.3.0 with the package revisions in environment.json, Rust 1.100.1, SQLite 3.45.1 and CPython 3.12.3. The local run records its distinct versions. Lean 4.19.0, Verso v4.19.0-patch1, ReportLab 4.4.10 and pdftotext produce and check the edition. Compiler and runner differences remain potential confounders for cross-host comparisons.
