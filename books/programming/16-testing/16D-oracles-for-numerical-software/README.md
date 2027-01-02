# 16D · Oracles for Numerical Software

Page 20 of the catalog PDF and languages.json require Julia, MPFR and Python. Run `bash code/check.sh` with Julia 1.11.7 and Python 3.12 on a CPU. The pinned Julia x86-64 Linux release has checksum `aa5924114ecb89fd341e59aa898cd1882b3cb622ca4972582c1518eff5f68c05`. The Julia runner reports the actual MPFR version through its library API. No GPU or throughput experiment is involved.

`code/oracles.jl` executes normal binary64 addition, MPFR evaluation at 256 and 512 bits, conversion under RoundNearest, and the three deliberately seeded variants. `code/score.py` independently computes the exact integer reference and classifies each pair. The run writes `evidence/results.csv`, `evidence/alarms.csv`, `evidence/julia-version.log` and `evidence/runtime.log`. The data file fixes the largest grid index. These are case-level correctness outcomes on a fixed grid rather than error-rate estimates for production code.

With Lean 4.19.0, run `cd lean; lake build`. [Oracle.lean](lean/Oracle.lean) proves the two-grid-step translation law, failure of a one-step law at a specific tie and the exercise witnesses in exact natural-number arithmetic. The argument assumes the nonnegative uniform grid and does not verify the Julia compiler or MPFR library. The executable comparisons establish correspondence on the declared finite grid.

The locked Verso project builds with `lake build manual` and `.lake/build/bin/manual` from `verso`. From the volume root run `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json`. PDF export uses lxml, ReportLab and Poppler.

## Primary references

- [Julia 1.11 numerical types and MPFR interface](https://docs.julialang.org/en/v1.11/base/numbers/).
- [Julia archived downloads and checksums](https://www.julialang.org/downloads/oldreleases/).
- [GNU MPFR 4.2.1 manual](https://www.mpfr.org/mpfr-4.2.1/mpfr.html), round-to-nearest and tie policy. See the run log for the bundled version.
