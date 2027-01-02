# 16U · Tests That Explain a Failure

Catalog PDF page 20 and `languages.json` require Python and pytest. Use Python 3.12 and pytest on Ubuntu 24.04. Run `bash code/check.sh` to execute the exact converter, the ordinary test suite and the two deliberate failures. The script reports the precise installed versions. Run an example with `python3 code/converter.py 32 F C`. It prints 0. In the lab, `code/solutions.py` implements the seeds and searches the declared probe order. The expected values in `data/conversions.csv` were calculated separately using reference equations and exact anchors.

The logs `evidence/runtime.log`, `evidence/mutation-probes.csv` and the two `evidence/pytest-*.txt` files distinguish passing converter tests from the named cases that fail when a mutation is deliberately selected. No statistical detection rate is claimed. Run `cd lean; lake build` under Lean 4.19.0. The [proof source](lean/Temperature.lean) gives `denominator_positive`, `encode_after_conversion` and `identity_formula` for the exact rational model with a positive input denominator. It includes a kernel-checked result for every exercise and audits each theorem's axioms. The Python Fraction implementation and pytest are exercised separately.

Use `cd verso; lake build manual; .lake/build/bin/manual` for the Verso project with its checked-in lockfile. From the volume root, render `python3 verso/portable.py verso/_out/html-single` and `python3 pdf/build.py verso/_out/book.json`, then run `python3 pdf/check_formats.py verso/_out/book.json`. Export requires ReportLab, lxml and Poppler.

## Sources checked 2027-01-02

- National Institute of Standards and Technology, [SI Units – Temperature](https://www.nist.gov/pml/owm/si-units-temperature), exact scale relations.
- Python Software Foundation, [Python 3.12 fractions](https://docs.python.org/3.12/library/fractions.html), exact rational input and arithmetic.
- pytest developers, [pytest 7.4 parametrization](https://docs.pytest.org/en/7.4.x/how-to/parametrize.html) and [assertion reporting](https://docs.pytest.org/en/7.4.x/how-to/assert.html).
- Lean developers, [Lean 4.19.0](https://github.com/leanprover/lean4/releases/tag/v4.19.0).
