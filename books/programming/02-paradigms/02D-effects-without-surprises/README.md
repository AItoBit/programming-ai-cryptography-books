# 02D · Effects Without Surprises

Page 6 and languages.json require OCaml and Haskell. code/effects.ml and code/Effects.hs each implement two handlers for one shared state-and-cancellation syntax. The CLI accepts bounded fixtures as described in the book. Lean is the additional specification and proof library. The Python oracle constructs the first-cancellation prefix directly.

Use OCaml 4.13.1, GHC 9.6.6, Lean 4.19.0, Verso v4.19.0-patch1, CPython 3.12.16 and ReportLab 4.4.10.

```bash
mkdir -p /tmp/effects02d
cp code/effects.ml /tmp/effects02d/
(cd /tmp/effects02d && ocamlc effects.ml -o effects-ml)
ghc -O2 -Wall -Werror -outputdir /tmp/effects02d code/Effects.hs -o /tmp/effects02d/effects-hs
/tmp/effects02d/effects-hs data/hand.csv
ocamlrun /tmp/effects02d/effects-ml data/hand.csv
python -B code/check.py /tmp/effects02d/effects-hs /tmp/effects02d/effects-ml "$(command -v ocamlrun)" /tmp/effects02d/replay
gzip -dc data/common.csv.gz | cmp /tmp/effects02d/replay/common.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The Lean library proves the exact agreement condition and minimal counterexample for the modeled effects. The OCaml and Haskell evidence is a bounded execution comparison, not a verified refinement from either compiler. The PDF/HTML check requires pdftotext. Individual counts, compiler versions and digests are recorded under evidence.
