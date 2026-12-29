# Lean checks for 32U, 32M, 32D, 32P and 32F

Install the toolchain named in `lean-toolchain`. In this folder run

```sh
lake build
lake env lean --run Main.lean
```

The proofs use Lean 4.19 and its standard library. There is no Mathlib dependency. See the [captured output](../evidence/lean.log).

| Study | Source | What Lean checks |
| --- | --- | --- |
| 32U 1.1–1.3 | [Matrix](Series32/Matrix.lean) | Omitted term, oversized tile and equality of the padded and ordinary integer dot products at every positive width |
| 32U 2.1–2.3 | [Matrix](Series32/Matrix.lean) | Stride, order of terms for one output and progress with a clipped endpoint |
| 32U 3.1–3.3 | [Matrix](Series32/Matrix.lean) and [executable](Main.lean) | Unique quotient and remainder at width 16, the five final writers, edge zeros, the five shapes, 500 combinations and 729 host cases |
| 32U 4.1–4.3 | [Evidence](Series32/Evidence.lean) | Source loads, synthetic medians, exact median durations of the recorded batches and all seven paired inequalities |
| 32U 5.1–5.3 | [Evidence](Series32/Evidence.lean) | First failure, three required diagnostics and completeness of an ordered event log |
| 32M | [Heat](Series32/Heat.lean) | A discrete maximum principle with denominator cleared, row distribution, final time identity and payload |
| 32D | [Mixed](Series32/Mixed.lean) | Relative squared norms in the two eigenvector directions, the small-residual probe and an exact correction |
| 32P | [Accelerators](Series32/Accelerators.lean) | Cancellation, interior impulse, reduction lengths and failure of the signal budget |
| 32F | [Communication](Series32/Communication.lean) | Payload regrouping, count inequality and the guest example |

The running checks use the CUDA input generator on each geometry. Python and the flat C++ tests also exercise other data. Lean works with mathematical integers and natural numbers. The log and timing theorems are about explicitly supplied data and an abstract acceptance rule. They cannot attest to a device run, floating-point behavior, filesystem integrity or race freedom. The measured arrays in `Evidence.lean` contain integral nanoseconds per twenty launches. The [event verifier](../code/opencl/review.py) independently reconstructs those batches from timestamps.
