# 17M · Following a Request Across Services

The catalog PDF (page 21) and languages.json specify Go, OpenTelemetry and SQL. Run `bash code/check.sh` with Go 1.22 or later, a C compiler for SQLite, and outbound access to the public Go module proxy on first setup. The checked-in Go module fixes OpenTelemetry at 1.32.0 and go-sqlite3 at 1.14.24. The compiled SQLite version and the actual Go version are logged. Use `go run -mod=readonly . ../data/inventory.sql ../evidence/spans.csv` from `code` to reproduce the test after module setup.

The three HTTP servers run on loopback in one process. The experiment holds one SQLite query in the registered `lab_pause` function, then lets a second request reach the single-permit gate. Recorded queue and query spans are real local elapsed time under deliberately imposed conditions. They are not production percentiles. Lean proofs in [Trace.lean](lean/Trace.lean) cover parent links, trace identity and non-overlapping interval calculations under explicit hypotheses. Build with `lake build` in `lean` and read `evidence/lean.log` for the axiom audit. The Go test verifies recorded span IDs, remote parent extraction and both SQL responses.

Use `lake build manual` and `.lake/build/bin/manual` under `verso` to rebuild from the checked-in manifest. From the book root use `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json`.

Primary references: [OpenTelemetry Go instrumentation](https://opentelemetry.io/docs/languages/go/instrumentation/), [W3C Trace Context](https://www.w3.org/TR/trace-context/) and [SQLite application-defined SQL functions](https://www.sqlite.org/appfunc.html).
