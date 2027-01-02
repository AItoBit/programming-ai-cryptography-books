# 13F — Can a Language Guide Test Itself?

The PDF catalog page 17 and languages.json specify Python, D, Nim and Crystal. The guide contains literal expectations and four local versions of the same teaching library. No guide or emitter edits are made between candidates. Results quantify detection of controlled library revisions with the available compilers.

Run `bash code/check.sh` with Python 3.12, `ldc2`, `nim` and `crystal` on PATH. Actual installed versions are recorded in evidence/runtime.log. The four backend files are under code; the common generator is code/lab.py. Find all emitted examples, exact observations and per-version verdicts under evidence. Each code path exercises the guide examples and is part of the executable solutions. Run `(cd lean && lake build)` with Lean 4.19.0 to rebuild the audited model. The pinned Verso project and adjacent scripts regenerate PDF and HTML.

Primary references consulted 2 January 2027: [Python arithmetic expressions](https://docs.python.org/3.12/reference/expressions.html#binary-arithmetic-operations), [D expressions](https://dlang.org/spec/expression.html), [Nim system module](https://nim-lang.org/docs/system.html), and [Crystal integer API](https://crystal-lang.org/api/latest/Int.html).
