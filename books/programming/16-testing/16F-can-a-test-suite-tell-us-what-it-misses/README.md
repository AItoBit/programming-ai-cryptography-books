# 16F · Can a Test Suite Tell Us What It Misses?

Page 20 of the PDF and languages.json give Rust and Python. Run `bash code/check.sh` on a CPU with Rust supporting edition 2021 and Python 3.12. Rust implements the normalizer and four held-out changes, with an explicit baseline-only mode. Python uses independently specified label bounds and a reference normalizer, runs the forecasts, and scores escaped changes using a separate set of draws. The script prints the observed versions, compiles the complete Rust program and test executable, and executes both.

`data/study.json` fixes the initial suite, designs, sample count and seeds. `evidence/forecasts.csv` is produced before executing any change in the study process. `evidence/complete-domain.csv` records the 241 actual Rust outputs for every variant, and `evidence/held-out.csv` compares observed and exact escaped mass. The intervals are Wilson intervals conditional on individual draws from each artificial workload. They are not a model of unknown field inputs or correlations between variants.

Build [Coverage.lean](lean/Coverage.lean) with `lake build` from `lean` under the fixed Lean toolchain. `count_subset` applies when affected inputs all satisfy the missing-label predicate. `pinhole_escape` gives a removed premise, with an affected input inside a tested label. The declaration `exact_workload_mixture` verifies the mixed design's exact mass arithmetic and its comparison with the uniform design. Those proofs cover the mathematical predicate and the exercise witnesses. The program behavior and input sampling are checked separately.

Build the pinned Verso source from `verso` with `lake build manual` and `.lake/build/bin/manual`. Use `python3 verso/portable.py verso/_out/html-single` and `python3 pdf/build.py verso/_out/book.json` from the volume root. Check formats with `python3 pdf/check_formats.py verso/_out/book.json`.

## Primary references

- [The Rust Programming Language, Writing Automated Tests](https://doc.rust-lang.org/book/ch11-00-testing.html), and [Python 3.12 pseudorandom number generation](https://docs.python.org/3.12/library/random.html).
- Edwin B. Wilson, [Probable Inference, the Law of Succession, and Statistical Inference](https://doi.org/10.1080/01621459.1927.10502953), 1927. The lab reports a score interval for binomial indicators under its sampling design.
