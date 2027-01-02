import VersoManual
open Verso.Genre Manual

#doc (Manual) "Oracles for Numerical Software" =>
%%%
authors := ["AItoBit"]
%%%

# Decide whether the answer or the test is wrong

A test adds a small positive number to one. The mathematical sum is between two representable results. A second test adds a fixed shift to the same input and expects the rounded output to shift by the same amount. The first output agrees with a high-precision calculation, yet the translation test reports a failure. Is the implementation wrong, or is the proposed property invalid at a tie? The distinction matters when a relation becomes the test oracle and constrains an entire numerical library.

You need powers of two, integer quotient and remainder, and basic Julia or Python. We will work with a local binary64 grid where the expected result can be calculated exactly with integers. Julia executes the candidate operation and MPFR supplies two high-precision references. Python independently supplies an exact oracle and compares two translation rules. Then Lean proves the rules on the integer model and checks the counterexamples. This arrangement gives separate evidence about arithmetic, reference agreement and the behavior observed on the runner.

# Build an experiment with a controllable halfway case

Define U as the distance from one to the next larger binary64 value. It is two to the power negative 52. Define one input step as U divided by sixteen. For an integer k between zero and 95, evaluate the sum of one and k input steps. The input perturbation is exactly representable in binary64. Every exact sum is above or equal to one and remains in the same binade. Its candidate outputs are on the uniform grid indexed by an integer step count measured from one.

Write k as sixteen times q plus a remainder r between zero and fifteen. Below r equal to eight the nearer output has index q. Above eight it has index q plus one. At eight the two distances are equal. Select q when q is even, otherwise select q plus one. Equivalently, divide k plus eight by sixteen using the integer quotient, then subtract one precisely when k has remainder eight modulo 32. That last condition names exactly the ties for which the lower result is even.

For k equal to seven, eight and nine the correct output indices are zero, zero and one. For k equal to 24 the tie rounds to two. These four cases exercise both parity classes and both sides of a boundary. Changing the start value away from one or crossing an exponent boundary could change the spacing. The proof in this chapter assumes the declared uniform region.

# Build reference and relational oracles

The MPFR route constructs the dyadic perturbation exactly, adds it to one with 256 or 512 bits of precision, then explicitly rounds to binary64 with nearest rounding. The exact sums in this domain need far fewer bits, so both precisions should agree. The Python route obtains the integer output index by division and remainder. A match between these formulations on all grid points helps identify errors in constructing the reference. Merely repeating a calculation at two precisions would be weaker because both repeats could share incorrect input decoding.

The first metamorphic rule shifts k by 32 input steps, or two output steps. The lower and upper candidate outputs shift together. A tie's parity is unchanged by adding two to both indices. The resulting rounded output must therefore shift by two. The second proposed rule shifts by sixteen and asks for an output shift of one. That changes the parity of both candidate indices. Near ties the expectation may fail even for a correct implementation. At k equal to eight the correctly rounded output is zero. Shifting to 24 yields two, where the one-step rule predicts one.

For every base input from zero to 63, form its endpoint and check the corresponding relation. The observed classification labels a pair wrong if either endpoint disagrees with the independent integer oracle. Under that definition a false alarm flags a wholly correct pair and a missed error leaves a wrong pair unflagged. Labels apply to pairs rather than individual evaluations. The exact check uses the MPFR references at both endpoints. The two shift checks use only the pair's two results. Constant differences in an implementation can cancel in the relational comparison, so passing the relation cannot substitute for the high-precision check.

# Seed faults with different signatures

The truncation mutation always takes the lower output. At k equal to nine it returns zero instead of one. At k equal to 41 it returns two instead of three. Its outputs still differ by two, so the valid relation misses this wrong pair. The competing tie mutation chooses the odd index exactly at ties. It reverses correct choices but also shifts by two on the valid pairs. These examples show that the relation captures parity and spacing consistency while leaving multiple possible absolute answers.

A third variant changes only the result at k equal to 24 by one step. Its paired result at 56 is unchanged, so the relation detects the isolated error. A relation is most useful when the defect breaks the invariance it is designed to check. An exact oracle can reveal a systematic offset which the relation cancels. Conversely, relational tests make it possible to probe input sets where calling a high-precision oracle on every input is expensive.

On this grid the exact MPFR check is expected to agree with the integer labels. The valid two-step test should produce no clean alerts, miss 30 truncation pairs and four odd-tie pairs, and detect the single affected pair for the isolated change. The one-step rule should raise four false alarms for clean code. The native solution checks these counts against measured outputs. Fixed neighboring cases are correlated. Counts on the chosen grid cannot establish general rates for arbitrary numerical libraries.

# Prove the valid relation and its limits

In `lean/Oracle.lean`, the definition `rounded` computes the exact grid index using quotient and the tie correction. In `two_ulp`, adding 32 leaves the remainder modulo 32 unchanged and increases the quotient after adding eight by two. The same correction therefore applies before and after the shift. Subtracting one does not underflow at a corrected tie, because the shifted quotient after adding eight is at least one. The result is the desired equality. The theorem is stated for all natural grid indices in the abstract model. The correspondence to binary64 is limited to the fixed binade assumed in the experiment.

The declaration `truncated_translates` follows from dividing a value plus 32 by sixteen. That property is mathematically correct for the defective output rule too. `one_ulp_false_alarm` identifies the invalid proposed law, and `missed_truncation` checks the explicit wrong pair. `detected_spike` confirms why the isolated change is visible. The proof library concerns exact integers. It does not compile or prove floating-point instructions, or establish an MPFR correctness theorem.

With n grid points, the lab makes two high-precision evaluations per point and a number of comparisons proportional to n. The price of a high-precision call depends on its selected arithmetic precision and the operation. The two relational comparisons do not increase operand precision. This is a work description based on the implementation. The laboratory reports no timing advantage.

# Exercises

**Predict the corners.** Compute the four expected results for indices seven, eight, nine and 24. Explain which two cases are ties.

**Design a valid shift.** Explain why adding one output unit fails at the tie at eight. Calculate the alternative endpoint that preserves the parity of the tie.

**Show a miss or a detection.** Explain why truncation survives the valid relation at nine and why the isolated change at 24 does not.

# Worked solutions

**Predict the corners.** The correct indices are zero, zero, one and two. At eight the lower index zero is even. At 24 the upper index two is even. The Julia program actually rounds the four dyadic values, the Python solution checks the observed outputs, and `ties_and_neighbors` proves the four integer equalities.

**Design a valid shift.** The one-step relation takes eight to 24, where an even tie rounds to two, contrary to its prediction of one. The valid shift takes eight to 40. Its nearest-even answer is two, matching zero plus two. The two witness lemmas and the two native runs check these results.

**Show a miss or a detection.** Truncation returns zero and two at nine and 41, both shifted by one from the correct values. The defect cancels in the difference. At 24 and 56 an isolated change affects only the first value, so the expected difference of two is broken. The native scores and the Lean witnesses establish the two outcomes at their respective levels.

# Try the boundary where the premise ends

Would a translation oracle that first checks binade membership avoid false alarms when the grid crosses a power of two? Choose representable points on both sides of two with exact dyadic inputs. Compare a fixed-shift relation with one that accounts for the spacing on both sides. Reserve the offset, truncation and tie mutants as independent cases. One clean counterexample for an accepted pair disproves the guarded relation. One missed mutant does not disprove the relation and does weaken its usefulness as an error detector.

Run `bash code/check.sh` to launch the Julia and MPFR evaluation and then Python. The [Julia numerical reference](https://docs.julialang.org/en/v1.11/base/numbers/) documents the precision and rounding API. The [GNU MPFR manual](https://www.mpfr.org/mpfr-4.2.1/mpfr.html) describes the nearest rounding convention. Inspect the grid and pair CSVs separately to see exactly which outcomes were observed and under which comparison.
