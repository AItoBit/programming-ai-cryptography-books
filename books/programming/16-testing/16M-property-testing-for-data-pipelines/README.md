# 16M · Property Testing for Data Pipelines

PDF page 20 and languages.json specify Haskell, Scala and Python. Run `bash code/check.sh` on Ubuntu 24.04 with `ghc libghc-aeson-dev scala libgoogle-gson-java default-jdk-headless`. The script runs GHC/Aeson, scalac/Gson and Python 3.12 and prints the observed versions. Haskell and Scala are independent JSON and counted-wire implementations. Python generates the shared corpus, implements both representations, compares all responses, and performs shrinking. The reader contract is the documented lowercase ASCII key and arrays of signed 32-bit integers. The wire decoder is exercised on canonically emitted fields. The lab validates deliberate count and range negatives through Python and schema negatives in each native program.

The archived corpus and trace are in `evidence/results.json`. The input seed and hand-authored cases live in `data/cases.json`. See [Pipeline.lean](lean/Pipeline.lean) for the count invariant, signed bounds, loss-of-empty model and exercise witnesses. From `lean`, use `lake build` with the pinned Lean toolchain. The proof assumes a typed packet and leaves JSON primitives and tokenization to execution evidence.

From `verso`, run `lake build manual` and `.lake/build/bin/manual` with the manifest. From the volume root, run `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json` with ReportLab, lxml and Poppler installed.

## Primary references

- [Aeson implementation and API](https://github.com/haskell/aeson) and [Gson](https://github.com/google/gson), library source and number representation.
- [Python 3.12 JSON](https://docs.python.org/3.12/library/json.html), conversion between arrays and lists.
- Koen Claessen and John Hughes, [QuickCheck](https://doi.org/10.1145/351240.351266), ICFP 2000. The project uses a reproducible custom generator and shrinker.
