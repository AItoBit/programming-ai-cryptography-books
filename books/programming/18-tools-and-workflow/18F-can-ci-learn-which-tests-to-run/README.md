# 18F · Can CI Learn Which Tests to Run?

Catalog page 22 and languages.json require Python and SQL. The harness also uses Git and Bash for the actual historical replay. Run `bash code/check.sh` with Python 3.12, Git and SQLite. The script records exact versions. The history is authored and synthetic, while Git commits, test executions and child CPU-time accounting are real observations on the runner. The independent selector queries are in `code/select.sql` and `code/report.sql`. Inputs, commit IDs, raw timing rows, SQLite database and aggregate output are included.

The first four edits train the path association. The following six edits are replayed without importing their failure labels into training. Policy and synthetic test costs are measured on one Linux runner. Timing excludes Git archive creation and SQL planning and includes each test's Python subprocess startup. Validate holdout labels by comparing selected output to the matching full suite. A rate is reported only when the measured difference is positive.

[Selection.lean](lean/Selection.lean) proves chronology, comparisons of miss predicates and positive-saving arithmetic. It does not prove the SQLite engine, timings or future accuracy. Build with `lake build` in `lean`, then `lake build manual` and `.lake/build/bin/manual` in `verso`. Export from the volume root with `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json`.

References: [Predictive test selection at Meta, 2018](https://engineering.fb.com/2018/11/21/developer-tools/predictive-test-selection/), [SQLite SELECT](https://sqlite.org/lang_select.html), and [Python 3.12 child resource accounting](https://docs.python.org/3.12/library/resource.html).
