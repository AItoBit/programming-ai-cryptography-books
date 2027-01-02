# 15F · Can Comments Track Changing Code?

Page 19 of the catalog PDF and `languages.json` require Python and Git. Run `bash code/check.sh` with Python 3.12 and Git. The script writes seven real commits containing authored synthetic source and prose to a fresh local repository. It then gets both files by revision using Git and runs the linked doctests. Only the checked-in fixture code is executed. `data/readings.csv` contains separately specified manual judgments about numeric behavior, prepared without consulting the detector's output. These are authored case readings, with no claim of a second reviewer or representative sampling.

The recorded versions and aggregate counts are in `evidence/runtime.log`. The output CSV retains commit IDs, example counts and classified outcomes. `evidence/diagnostics.txt` contains the actual failed-example comparisons. `code/drift.py` includes the executable solutions. Run `cd lean; lake build` with Lean 4.19.0 and inspect [Drift.lean](lean/Drift.lean) for `above_upper`, `singleton_interval`, `alert_spec`, `every_case_counted` and the four exercise declarations. The model concerns natural-number clamping with ordered bounds, text equality and classification. Git and doctest correspondence is tested by execution.

Use `cd verso; lake build manual; .lake/build/bin/manual` for the locked Verso project. From the book root, run `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json`. ReportLab, lxml and Poppler are required for the export checks.

## Sources checked 2027-01-02

- Python Software Foundation, [Python 3.12 doctest documentation](https://docs.python.org/3.12/library/doctest.html), especially precise matching and exception examples.
- Git project, [git show 2.43.0](https://git-scm.com/docs/git-show/2.43.0) and [git log 2.43.0](https://git-scm.com/docs/git-log/2.43.0). The actual CLI version is in the runtime log.
- Lean developers, [Lean 4.19.0](https://github.com/leanprover/lean4/releases/tag/v4.19.0). Verso revisions are fixed in its manifest.
