# 06M · Designing a Small Module System

Page 10 and languages.json require OCaml and Standard ML. Each implementation provides a signature, a reusable operations functor and two abstract rectangle representations. The public domain uses integer bounds from -1,000,000 through 1,000,000, half-open containment and positive-area intersection.

```bash
python3 code/check.py --generate
bash code/build-and-test.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

The script uses ocamlc and ocamlrun, Poly/ML as poly, Python 3 and ripgrep for the diagnostic checks. Override the compiler paths through OCAMLC, OCAMLRUN or POLY. The observed versions are OCaml 4.13.1, Poly/ML 5.7.1 and CPython 3.12.16. Both languages checked 306 cases in two representations and rejected the representation-leak client. The result file records the exact normalized observations. The Lean model uses Lean 4.19.0, with the formal audit under evidence/. The edition uses Verso v4.19.0-patch1, ReportLab 4.4.10 and pdftotext.

