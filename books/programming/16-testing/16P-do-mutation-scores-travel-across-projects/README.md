# 16P · Do Mutation Scores Travel Across Projects?

The catalog PDF on page 20 and languages.json specify Java, Python and R. Run `bash code/check.sh` with JDK 17, Python 3.12, and base R on Ubuntu 24.04. The exact versions appear in `evidence/runtime.log`. Java runs two synthetic libraries and eight versioned changes. Python verifies the baselines against independently written references and evaluation inputs, then freezes the kill matrices and ordered-prefix budgets. Base R computes descriptive summaries; no CRAN packages are needed.

`data/design.json` fixes the domains and seeds. The operation-level outcomes, actual tested sample sizes, budgets and summaries are recorded in the three evidence CSV files. The total of enabled operations is the chosen size proxy, with one or three operations per family. It does not estimate the effect of production project size. The study classifies only the two deliberately constructed equivalent mutations as equivalent. The rest have explicit input witnesses.

[Mutation.lean](lean/Mutation.lean) proves the equivalence of the reordered leap expression and the identity change to a run count. The prefix theorem assumes the same mutant and tests added after an unchanged prefix. Build the library with `lake build` from `lean` under its fixed Lean compiler. The bound and witnesses are model claims, with Java behavior checked at the recorded cases.

For the book build, see the pinned Verso manifest. Run `lake build manual` and `.lake/build/bin/manual` in `verso`. From the book root use `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json`, and `python3 pdf/check_formats.py verso/_out/book.json`. These export commands need lxml, ReportLab and Poppler.

## Primary references

- René Just and coauthors, [Are Mutants a Valid Substitute for Real Faults in Software Testing?](https://homes.cs.washington.edu/~rjust/publ/mutants_real_faults_fse_2014.pdf), FSE 2014. The experiments in this book are intentionally small and use independent synthetic programs.
- [Oracle Java SE 17 language specification](https://docs.oracle.com/javase/specs/jls/se17/html/index.html), [Python 3.12 calendar](https://docs.python.org/3.12/library/calendar.html), and [base R documentation](https://stat.ethz.ch/R-manual/R-devel/library/base/html/00Index.html).
