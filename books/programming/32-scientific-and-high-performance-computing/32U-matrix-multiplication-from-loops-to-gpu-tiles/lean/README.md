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

## Proofs for the algorithms and worked exercises

Run `python audit.py` in this directory with Lean 4.19.0 on PATH. The [audit](audit.py) builds the library, runs the executable, requests `#print axioms` for each listed theorem and compares the recorded inputs in Lean with the files used in the book. See the [complete audit transcript](../evidence/lean-audit.log). The permitted standard Lean foundations are `propext`, `Classical.choice` and `Quot.sound`. The comparison of recorded data uses Python outside the proof kernel.

### 32U · All fifteen exercises

Combine the first five rows above with [Kernel](Series32/Kernel.lean). The theorem `equal_cells` proves the result for all valid cells of any rectangular integer product at any positive width, using independently guarded input reads. `in_bounds`, `owner`, `unique_owner` and `distinct_stores` justify valid flat addresses and one output owner per legal coordinate. `safe_sum` bounds every prefix for the experiment's input limits. `first_bad` and `release_iff` cover arbitrary finite test schedules. Shared loads must be visible before consumption. The formal model assumes the required synchronization.

### 32M · Five heat exercises

The [laboratory](../verso/Series32/Labs/Heat.lean) and [HeatExercises](Series32/HeatExercises.lean) use exact integer scales. Exercise 1 proves the maximum principle holds for all stencils precisely when `4p ≤ q` for nonnegative p and positive q. Exercise 2 checks the reported refinement ratios. Exercise 3 proves row counts and boundaries. Exercise 4 uses `one_row_fails` to give an explicit counterexample at two steps. Exercise 5 reconstructs the measured quartiles and median. The [halo theorem](Series32/Halos.lean) proves equality throughout the shrinking band by induction. `heat_maximum` handles repeated time steps. The continuous sine solution and observed convergence order remain analytic and numerical arguments respectively.

### 32D · Five error-budget exercises

[Refinement](Series32/Refinement.lean) models the scaled 16-row operator. `along_e`, `orthogonal` and `exact_rhs` solve Exercise 1. `coordinates` and `norm_squared` connect the two-coordinate counterexample in Exercise 2 to the full vectors. [Budgets](Series32/Budgets.lean) checks the recorded residual and forward-error thresholds for Exercise 3. Exercise 4 proves rounding on the two relevant local grids, the loss of row sums and the kernel characterization `kernel_iff`. Exercise 5 uses `exact_correction` and a sufficient test conditional on the norm bound. The local tie rule does not model the entire floating-point LU implementation.

### 32P · Three accelerator exercises

[Reduction](Series32/Reduction.lean) proves `tree_exact` for a power-of-two lane group, `reduce_exact` for repeated padded passes and `stencil_signal` for the full row-major operation. The latter accounts for four boundary sums, counting corner values twice. [Tradeoffs](Series32/Tradeoffs.lean) checks the corner and interior impulses, incomplete block and signal acceptance criteria in `corner`, `tail` and `two_tests`. These are exact-arithmetic predictions. The disagreement with the binary32 tree is observed experimentally.

### 32F · Three communication exercises

[Halos](Series32/Halos.lean) proves `jacobi_halo` for a correct shrinking region with matching initial data and `jacobi_contraction` under a common right-hand side. [Tradeoffs](Series32/Tradeoffs.lean) checks the monitor ledger, startup threshold, best tested depth and equal stopping schedule in `ledger`, `break_even`, `optimum` and `confounding`. The cost inequality assumes constant rates, no overlap and identical bandwidth cost. Actual latency, compiler behavior, race freedom, MPI execution and physical multi-host scaling are separate empirical questions.
