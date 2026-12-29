# 32D · Mixed Precision With Error Budgets

**A passing residual can describe a failing solution.** At condition number 4,194,304 the fifth mixed correction passed the residual budget. Its solution error was still 748 times the allowed value. The eighth correction passed both tests. Inspect [the individual steps](results/trace.csv), [the final comparison](results/summary.csv) and [the independent probe](results/probe.csv).

## The experiment

Let e be a column of 16 ones and v be the column (+1, −1, +1, −1, …). Set τ equal to 2 raised to −p and define

    A = I − (1 − τ) eeᵀ / 16
    b = τe + v
    x* = e + v

The projection eeᵀ/16 has eigenvalue one along e and zero on every vector orthogonal to e. Since the components of v sum to zero, Av = v and Ae = τe. Thus Ax* = b. The symmetric positive definite matrix has eigenvalues τ and 1, so its two-norm condition number is exactly 2ᵖ. All inputs here are exactly representable in binary64.

Each run uses the same scalar LU algorithm with partial pivoting and the earliest row winning a tie. We cache the binary32 factors of the rounded matrix. Both refinement arms start at the same binary32 solution. On every step they compute the residual r = b − Ax, solve the correction equation with the cached factors and binary32 right-hand side, then update x.

| Arm | Factors and triangular solves | Residual data and arithmetic | Update and storage |
| --- | --- | --- | --- |
| Low | FP32 | FP32 | FP32 |
| Mixed | FP32 | FP64 | FP64 |
| Audit | MPFR 256-bit solve and exact known solution | MPFR 256-bit | Measures both arms |

The two arms change both residual and update precision. This design does not identify their independent effects. Matrix-vector products sum columns in increasing order without contraction. The Julia implementation uses scalar loops with no BLAS calls. We compute a separate MPFR solution and require relative agreement with the exact formula within 1e−55. The error calculation uses the exact target represented in MPFR. A second program uses exact rational arithmetic and the rank-one identity to check every mixed trajectory.

## Two acceptance tests

The relative residual is ‖b − Ax‖₂ / ‖b‖₂. The relative solution error is ‖x − x*‖₂ / ‖x*‖₂. Both are evaluated against the original system under MPFR. The experimental budgets are respectively 1e−12 and 1e−9, with at most eight corrections. A zero computed residual, an unchanged update or a cycle can stop the solver earlier. Only the audit can declare both budgets met. A production solver without a reference needs a condition estimate and a justified forward-error bound.

| p | FP32 start residual | FP32 start error | Mixed steps | Mixed residual | Mixed error |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 1.889e−7 | 1.602e−7 | 1 | 1.235e−14 | 8.921e−15 |
| 12 | 2.192e−7 | 2.382e−4 | 2 | 1.056e−14 | 2.278e−11 |
| 16 | 3.108e−7 | 1.051e−2 | 4 | 1.041e−14 | 4.152e−10 |
| 20 | 1.347e−7 | 3.928e−2 | 6 | 2.116e−15 | 4.365e−10 |
| 22 | 1.596e−7 | 1.616e−1 | 8 | 6.230e−16 | 2.306e−10 |
| 24 | 2.159e−7 | 6.364e−1 | 8 | 1.994e−10 | 1.431e−3 |

At p = 24 the mixed error decreases but misses both budgets at the cap. The FP32-only error at that point exceeds one. At p = 25, 30 and 46, the rounded stored matrix loses rank. Its diagonal is 15/16 and every off-diagonal is −1/16. The computed row sum of these stored entries is exactly zero. Both arms decline to factor it. Blank entries in the summary indicate unavailable results. Changing only the residual precision cannot recover information destroyed by rounding the factors' input matrix.

## A counterexample that needs no solver

Take the candidate x = v. Its relative residual is τ / √(1 + τ²), since e and v are orthogonal with equal norms. Its relative forward error is 1/√2. At p = 46 the relative residual is 1.42108547e−14 while the relative error is 0.70710678. This deliberately chosen candidate is independent of LU and remains meaningful when the rounded matrix loses rank.

For a nonsingular A, the relative forward error is bounded by κ₂(A) times the relative residual. To see this, express the error as A⁻¹ times the residual and use ‖b‖₂ ≤ ‖A‖₂ ‖x*‖₂. At p = 22 the residual target alone bounds the error only by 4.194304e−6. A sufficient worst-case residual target for the 1e−9 error budget would be about 2.38419e−16. The actual direction of the residual can make that bound conservative.

## Reproduce locally

Use Julia 1.11.9 with MPFR 4.2.1. Only Julia Base and the Python standard library are needed for the numerical audit. Run in this directory. The first command requires a new output directory and leaves the archive intact.

```sh
julia --startup-file=no --threads=1 --math-mode=ieee refine.jl run
python verify.py run
python verify.py results
```

The summary labels each arm’s stop condition. The trace separates the working residual from the audited residual. [The replay vectors](results/vectors.csv) give the round-trip binary64 decimal values of every mixed iterate and each component of its binary64 residual, indexed from row one. The CUDA program regenerates A and b from p, so the inputs are determined without an external data source.

Compile the portable residual replay and compare all 688 entries for numerical equality. Signed zero is treated as equal.

```sh
c++ -x c++ -DCPU_ONLY -O3 -std=c++17 -fno-fast-math -ffp-contract=off residual.cu -o replay
./replay results/vectors.csv
```

For a compatible NVIDIA machine choose its architecture and expose the intended device as index zero.

```sh
nvcc -std=c++17 -O3 --fmad=false -arch=sm_80 residual.cu -o replay_cuda
./replay_cuda results/vectors.csv
```

The CUDA code assigns one row of one saved iterate per thread and computes the residual in binary64. It tests the residual stage only. It does not execute the LU factorization or the update on the GPU. NVIDIA execution remains pending. See [the verification record](results/checks.txt) for what ran locally.

## Further reading

Erin Carson and Nicholas J. Higham, [Accelerating the Solution of Linear Systems by Iterative Refinement in Three Precisions](https://doi.org/10.1137/17M1140819), SIAM Journal on Scientific Computing 40(2), A817–A847, 2018. Their distinction between solve, working and residual precisions motivates the design. The examples and measurements above are original to this study.

The [Julia number types manual](https://docs.julialang.org/en/v1/base/numbers/) describes BigFloat, MPFR and scoped precision. References consulted 29 December 2026.
