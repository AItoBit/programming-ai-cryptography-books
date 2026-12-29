import VersoManual

open Verso.Genre Manual

#doc (Manual) "Mixed Precision With Error Budgets" =>
%%%
authors := ["AItoBit"]
%%%

32D laboratory. A solver seems to finish on its fifth correction. Work through five exercises to decide whether the answer is ready to use.

# Build a system with a known answer
%%%
tag := "part-01"
%%%

Choose a nonnegative integer p and set q to two raised to p. Write e for sixteen ones and v for alternating signs beginning with plus one. This Julia fragment constructs the system at p equal to 22. Subtracting a scalar from every entry of the identity changes the matrix in one direction.

```
p = 22
tau = ldexp(1.0, -p)
v = [isodd(i) ? 1.0 : -1.0 for i in 1:16]
A = [(i == j ? 1.0 : 0.0) - (1-tau)/16
     for i in 1:16, j in 1:16]
b = v .+ tau
```

## Exercise 1 · Find the solution without elimination

Multiplying a vector by A subtracts its mean times `1 - tau` from each component. The mean of e is one, so A sends e to e divided by q. Every zero-mean vector passes through unchanged, including v. Consequently e plus v solves the system. Its entries alternate between two and zero.

These orthogonal spaces span all sixteen dimensions. Their positive eigenvalues are `1/q` and one, giving a two-norm condition number of q. The [Lean proofs](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Refinement.lean) clear denominators by scaling A by `16q`. Theorems `along_e`, `orthogonal` and `exact_rhs` establish the three actions on integer numerators.

# Hide a large error
%%%
tag := "part-02"
%%%

Define the relative residual as the length of `b - Ax` divided by the length of b. Define relative forward error as distance from the exact solution divided by its length. Use Euclidean lengths throughout.

## Exercise 2 · Submit v as the answer

The missing vector is e, of squared length 16. The true solution has squared length 32 because e and v are orthogonal. The relative error is therefore one divided by the square root of two, independently of p.

The residual is e divided by q. Divide its squared length by that of b to obtain `1/(1 + q*q)`. Lean's `coordinates` and `norm_squared` justify the two-coordinate reduction on the original sixteen entries. The [probe data](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/results/probe.csv) test the prediction without solving a system.

```
p | Relative residual | Forward error
12 | 2.441e-4 | 0.707107
24 | 5.960e-8 | 0.707107
46 | 1.421e-14 | 0.707107
```

At p equal to 46, a residual threshold of `1e-12` admits this candidate. Its error exceeds a `1e-9` budget by more than seven hundred million times. The matrix almost erases the missing component when testing the equations.

# Decide when to stop
%%%
tag := "part-03"
%%%

The [Julia solver](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/refine.jl) factors a binary32 matrix with partial pivoting. Both runs reuse these factors and the same initial solution. Mixed refinement computes the residual and accumulates corrections in binary64. The control uses binary32 throughout. Each correction solve uses binary32 in both runs.

## Exercise 3 · Apply both budgets at p equal to 22

The [trace](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/results/trace.csv) contains separate working and audited residuals. Use the audit against the original problem with 256-bit MPFR arithmetic. The table shows selected mixed corrections.

```
Step | Relative residual | Forward error
4 | 9.340e-12 | 8.725e-6
5 | 8.874e-13 | 7.481e-7
6 | 5.913e-14 | 6.412e-8
7 | 5.990e-15 | 6.167e-9
8 | 6.230e-16 | 2.306e-10
```

Step five first meets the residual target. Dividing its error by `1e-9` gives about 748. Step seven still misses by a factor of six. Accept step eight. At the same cap the control's forward error is roughly 0.0505. The two runs change both residual evaluation and accumulation, so their difference cannot isolate either change.

# Locate the lost direction
%%%
tag := "part-04"
%%%

At p equal to 24 the [mixed run](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/results/summary.csv) reaches the eight-correction cap with forward error 0.001431. At 25 both runs stop before factorization. What changed?

## Exercise 4 · Compute the rounding midpoint

Each off-diagonal approaches minus one sixteenth from above. The binary32 gap towards zero there is two raised to minus 28. The offset from the limiting value is `tau/16`. At p equal to 25 the offset is exactly half a gap. Round-to-nearest with ties to even selects the endpoint with an even last bit, minus one sixteenth. The diagonal's offset is already below half its local spacing.

```
p | Offset from limit | Stored row sum
24 | 2^-28 | 15 times 2^-28
25 | 2^-29 | 0
30 | 2^-34 | 0
46 | 2^-50 | 0
```

Here the row sum means the exact sum of the stored entries. Every row at 25 contains one diagonal of 15 sixteenths and fifteen negative sixteenths. With these coefficients as inputs, `kernel_iff` proves that exactly the constant vectors disappear. By `op_total` every possible output sums to zero while the original b sums to `16/q`. Theorem `incompatible_rhs` formalizes the contradiction. Computing a more accurate residual cannot supply an inverse for this stored matrix.

# Test the correction independently
%%%
tag := "part-05"
%%%

## Exercise 5 · Derive a stopping rule without an oracle

For a correction d, the new residual equals the old residual minus Ad. Lean's `residual_update` proves this identity. If Ad equals the residual exactly, `exact_correction` recovers the target in one step. Real runs introduce rounding during the solve and update.

Multiplying the residual by the inverse bounds absolute solution error. Use the inequality `norm(b) <= norm(A) norm(x_true)` to bound relative error by q times relative residual. At p equal to 22, dividing `1e-9` by 4,194,304 gives a sufficient threshold of `2.38418e-16` after rounding down. Even step eight misses this conservative test. The reference solution shows why that sufficient test can reject an accurate result.

Run the [independent audit](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/verify.py) from the study directory with a fresh output path.

```
julia --startup-file=no --threads=1 --math-mode=ieee refine.jl run
python verify.py run
```

The audit checked 116 trace records. The [CPU replay](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/results/checks.txt) matched all 688 binary64 residual components. NVIDIA execution remains pending. For a broader analysis of working, solve and residual precisions, see [Carson and Higham (2018)](https://doi.org/10.1137/17M1140819).
