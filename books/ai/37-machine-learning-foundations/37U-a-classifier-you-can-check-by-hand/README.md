# 37U · A Classifier You Can Check by Hand

Draft undergraduate volume from page 41 of the catalogue. The project uses
Python and NumPy, fits logistic regression on eight labeled points, checks all
three gradient coordinates by centered differences and evaluates five separate
points. No other implementation language is required by the catalogue. Lean 4
provides the companion exact mathematical model.

## Reproduce

With Python 3.12, NumPy 2.2.6 and ReportLab 4.4.10:

```bash
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m unittest discover -s code -v
.venv/bin/python code/classifier.py
```

From the `lean` directory, use Lean 4.19.0 and run `lake build` followed by
`lake env lean Classifier.lean` to rebuild the proofs and print their axioms.
From `verso`, use the same Lean version and run
`lake build Book` and `lake env lean --run Main.lean`. The dependency manifest pins the
Verso revision and its transitives. For PDF, pass the resulting `book.json`
to `python ../pdf/build.py _out/book.json` from the Verso directory.
Generate the standalone HTML with `python portable.py _out/html-single`.

## Evidence and scope

The runnable solutions are in `code/test_classifier.py` and the exact
mathematical assertions are in `lean/Classifier.lean`. See the logs under
`evidence`. The tested array program and exact Lean model are separate.
The book derives the analytic gradient in prose. Formal verification of
the real-valued derivatives, the complete iterative optimizer and its
binary64 implementation remains open.
