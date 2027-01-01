# 03D · Semantics That Run and Prove

Page 7 and languages.json specify Lean 4. The model has one natural-number counter, sequencing and zero guards. Semantics.lean defines a structural evaluator, big-step and small-step judgments, and an executable single-step interpreter. The agreement theorem relates both judgments. The interpreter is proved sound and complete per step, deterministic, and sufficient to reach the evaluator's result at the structural weight bound.

Run from this volume's directory:

```bash
(cd lean && lake build)
(cd lean && lake env lean --run ../code/Main.lean) > /tmp/03D-examples.txt
cmp /tmp/03D-examples.txt data/examples.txt
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Lean 4.19.0 and Verso v4.19.0-patch1 are pinned. ReportLab 4.4.10 and pdftotext reproduce the PDF and check the editions. The suite executed 10,550 comparisons plus terminal, guard, fuel and ordered trace checks. See evidence/lean.log for the axiom audit and data/examples.txt for the exact outputs. The proofs concern the formal loop-free language and the executable Lean definitions. No performance measurements are included.
