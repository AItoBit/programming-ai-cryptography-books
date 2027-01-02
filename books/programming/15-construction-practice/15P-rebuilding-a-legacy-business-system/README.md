# 15P · Rebuilding a Legacy Business System

The catalog PDF, page 19, and `languages.json` require COBOL, Java and SQL. The original teaching implementation is GnuCOBOL. The ports use JDK 17 and SQLite. Python 3.12 is additional and orchestrates the executables, loads the shared synthetic fixture, and closes/reopens the SQLite database. No legacy production data is used.

Run `bash code/check.sh` with `cobc`, JDK 17, `sqlite3` and Python 3.12. The script prints exact observed versions and runs every laboratory case. The COBOL driver reads records on standard input, with an `END` terminator on a separate line. It accepts the laboratory's ASCII frame of at most 128 characters and ignores trailing spaces for logical width. Java receives the same frame and record terminator. The SQL port executes `charges.sql` over a table `records(position INTEGER PRIMARY KEY, raw TEXT NOT NULL)`; run it from the harness so strings and leading zeroes are bound without coercion. `code/journal.sql` defines the restart sink used across ports.

`data/wire.json` contains manually evaluated fixture outputs. `evidence/cases.csv` and `evidence/runtime.log` contain actual observations. The restart experiment tests transaction close and replay, with no power-loss or distributed durability claim. See [the rounding lemma](lean/Ledger.lean), `rounding_split`; [padding correctness](lean/Ledger.lean), `pad_preserves`; and [receipt invariants](lean/Ledger.lean), `replay_after_insert` and `conflict_refused`. The proof model covers exact arithmetic and a single-key logical update. Tests exercise the concrete parser, processes and database implementation.

Build proofs with `cd lean; lake build` and Lean 4.19.0. Build Verso with `cd verso; lake build manual; .lake/build/bin/manual` using the checked-in manifest. From the volume root use `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json`, and `python3 pdf/check_formats.py verso/_out/book.json` with ReportLab, lxml and Poppler available.

## Sources checked 2027-01-02

- GnuCOBOL project, [Programmer's Guide](https://gnucobol.sourceforge.io/HTML/gnucobpg.html), divisions, data pictures and numeric intrinsic functions. See runtime log for the installed compiler.
- Oracle, Java SE 17, [BigDecimal](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/math/BigDecimal.html) and [RoundingMode](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/math/RoundingMode.html#HALF_UP).
- SQLite project, [SQL expressions](https://sqlite.org/lang_expr.html), [transaction control](https://sqlite.org/lang_transaction.html), and [UPSERT](https://sqlite.org/lang_upsert.html). The runtime log records the library that executed both SQL modules.
- Lean developers, [Lean 4.19.0 release](https://github.com/leanprover/lean4/releases/tag/v4.19.0).
