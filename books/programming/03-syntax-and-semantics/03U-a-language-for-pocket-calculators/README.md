# 03U · A Language for Pocket Calculators

Page 7 and languages.json require Python and regular expressions. code/calc.py supplies both the tokenizer and the parser. code/test_calc.py compares complete trees and values with a restricted Python AST interpreter on 600 generated examples. Lean 4.19.0 adds executable token-level grammar and proofs. It does not certify the Python regular expression engine.

```bash
python3 code/calc.py '2+3*4'
python3 code/calc.py '(2+3)*4'
(cd code && python3 -B -m unittest -v)
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Recorded tools are CPython 3.12.16, Lean 4.19.0, Verso v4.19.0-patch1 and ReportLab 4.4.10. Python uses the standard library and its bundled re engine. The parity check requires pdftotext. The JSON fixtures retain exact reference trees, values or error positions. See evidence for the test, proof and format audits.
