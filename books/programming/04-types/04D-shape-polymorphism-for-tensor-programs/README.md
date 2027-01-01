# 04D · Shape Polymorphism for Tensor Programs

Page 8 and languages.json require Lean 4 and Python. The checker implements conservative symbolic trailing-axis broadcasting and contiguous explicit C-order reshape. NumPy is a concrete oracle, not part of the symbolic decision procedure.

```bash
python3 -m pip install -r code/requirements.txt
python3 -B code/check.py -v
python3 -B code/check.py --measure > /tmp/04D-coverage.csv
cmp /tmp/04D-coverage.csv data/coverage.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Observed versions were CPython 3.12.16, NumPy 2.3.5, Lean 4.19.0, Verso v4.19.0-patch1 and ReportLab 4.4.10. PDF parity checks use pdftotext. Evidence includes five executable exercise test groups, 8,649 concrete cases for each operation, and Lean proofs of model soundness with audit logs. The table records valid rejected cases, separately for every assignment. The numerical grid is not a benchmark or an estimate of real application workloads.

