# 37U · A Classifier You Can Check by Hand

Undergraduate volume from page 41 of the catalogue. The project uses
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
.venv/bin/python code/certify.py
```

From the `lean` directory, use Lean 4.19.0 and run `lake exe cache get`
and `lake build`. Then run `lake env lean Classifier.lean` and
`lake env lean Analysis.lean`, `lake env lean FiniteDifference.lean`, and
`lake env lean Enclosure.lean` to print the axioms of the stated results.
The lockfile pins Mathlib v4.19.0 and its dependencies.
From `verso`, use the same Lean version and run
`lake build Book` and `lake env lean --run Main.lean`. The dependency manifest pins the
Verso revision and its transitives. For PDF, pass the resulting `book.json`
to `python ../pdf/build.py _out/book.json` from the Verso directory.
Generate the standalone HTML with `python portable.py _out/html-single`.

## Evidence and scope

The [NumPy solutions](code/test_classifier.py) and [high-precision comparison](code/test_decimal_oracle.py)
are executable. The [interval verifier](code/certify.py) produces the dataset-specific certificate. The [integer library](lean/Classifier.lean) models the exact
first-step arithmetic and the [real analysis library](lean/Analysis.lean)
models the derivatives and paired iteration. [FiniteDifference](lean/FiniteDifference.lean) proves the finite-step bounds. [Enclosure](lean/Enclosure.lean) proves propagation for the exact model and preservation by outward widening.

| Exercise | Main declarations | Hypotheses and scope |
| --- | --- | --- |
| 1 | `originNumerator_training`, `meanLoss_first_gradient`, `catalogue_first_update` | Zero start and rate one for the supplied rows |
| 2 | `quadratic_centered`, `center_tendsto`, `catalogue_step_bound`, `centered_with_eval_error` | Positive step, nonempty batch, signed coordinates bounded by two. Error budgets are hypotheses in Lean and measured against enclosures in the supplied example |
| 3 | `firstStep_scores`, `firstStep_predictions`, `threshold` | Exact first-step predictions on the five listed inputs. Forty-step exact-real labels are certified on the supplied data |
| 4 | `positive_wrong_margin`, `stableSigmoid`, `extreme_loss` | The sign theorem excludes zero scores. Real bounds are independent of binary64 rounding |
| 5 | `pairedStep`, `fitPaired_zero_bias`, `fit_enclosed`, `Box.distance_le` | Zero initialization. The paired optimizer assumes the reflected opposite-label training rows. The numerical certificate covers these CSV inputs |

The [Lean transcript](evidence/lean.log) records the axiom audit. The
[Python transcript](evidence/python.log) records the observed results.
The exact-real central difference at the exercise step has truncation error at
most 2e-10. The outward-rounded Decimal verifier certifies the recorded NumPy
outputs for the supplied CSV examples under the documented Decimal arithmetic
contracts. A platform-wide implementation proof for NumPy or BLAS is outside
the scope of this dataset-specific certificate.
