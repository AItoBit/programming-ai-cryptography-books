import VersoManual

open Verso.Genre Manual

#doc (Manual) "The Shape of a Number" =>
%%%
authors := ["AItoBit"]
%%%

01M · Use C and Julia to measure what happens when a dot product changes its accumulation order. Check each result against an independently constructed high-precision sum.

# A correct formula with two different answers

You run a model on a new machine and get a different last digit. Before debugging the model or blaming the hardware, ask whether both executions added the same numbers in the same order. Even if the terms were identical, floating-point addition can produce different results when a reduction tree changes.

In this laboratory you will hold the inputs fixed, separate multiplication from accumulation, and change the sequence of additions explicitly. Two implementations will report the output bit patterns, the exact answer and the exact error. When the methods disagree, the comparison tells you where to investigate. When they agree, you will still compare them with a reference that does not share their rounding path.

You should know a little C, be comfortable with a Julia script, and understand how two finite lists form a dot product. You do not need a numerical analysis course. We'll derive the important spacing facts and translate them into small experiments. The project runs on a CPU in one thread.

# Chapter 1 · Find the gap between representable numbers

A normal binary64 number is represented with 53 bits of significand precision, counting the leading one. Think of the positive values in a band from a power of two up to its next power of two. Multiplying every significand in that band by the same scale constructs equally spaced values. In the band starting at 2 to the power 53, the spacing is two. In the previous band it is one. The gap changes at the common boundary.

Let M equal 2 to the power 53. The exact sum M + 1 lies halfway between M and M + 2. Under round-to-nearest, ties-to-even, it rounds to M because the stored significand of M ends in zero. The next addition gives M minus M, or zero. Now start with negative M and add one. The result moves toward zero, into the band whose spacing is one. That intermediate value is representable, and the final addition of M gives one. The original real dot product in both computations is one.

As soon as M doubles, the band below M has spacing two. Both the upward and the downward one-unit perturbations can be lost. The experiment traces this threshold from small exponents up to 1,023, with both signs of the initial large term. Sweeping one independent variable at a time makes the boundary visible without mixing it with a parser, seed or compiler change.

Lean's [`neighboringGrids`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L79) checks the critical operations in a local integer model with grid sizes one, two and four. [`tieGridEven`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L27) and [`tieGridOdd`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L31) explain which neighbor wins for a midpoint on an equally spaced grid. These results assume the input is on the grid or lies within the stated integer regime. The subnormal and product examples later in the book use separate scaling arguments.

## Lab 1 · Predict a change at one power of two

Use the three products M, 1 and negative M. Predict the forward and reverse outputs for M equal to 2 to the power 52, then 53, then 54. Check the tables for the corresponding positive sweep cases.

Solution. At 52 both outputs are one. At 53 the forward output is zero and the reverse output is one, because its first nontrivial addition moves below the exponent boundary. At 54 both outputs are zero. The executable C and Julia solution is the forward and reverse reducer with the named sweep fixtures. The Python test verifies the same three regions for both signs. Lean's [`orderMatters`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L84) and [`doubleBoundary`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L89) establish the modeled computations at the two boundaries.

# Chapter 2 · Choose which exact answer to compare with

There are two sensible reference questions. First, what is the exact dot product of the input binary64 values treated as real numbers? Second, what is the exact sum of the binary64 products after each multiplication has rounded? The gap between these references is product rounding. The gap between the second reference and a binary64 reduction exposes accumulation rounding. Keep all three values for a diagnosis.

Our fixtures store the actual bits of each operand. This avoids the ambiguity of decimal input parsing and ensures that the reference concerns the stored values. C converts each finite binary64 operand to a GMP rational, multiplies those rationals, and sums them exactly. It separately converts the already rounded products to rationals and adds them. Neither sum is first rounded back to a double. In particular, using a convenience conversion that truncates would quietly introduce the wrong rounding rule.

Julia independently converts each operand to a 4,608-bit MPFR BigFloat, performs the products and sums at that precision, and emits the resulting values as exact rational text. Why is that precision enough? Every finite binary64 value is an integer multiple of 2 to the power minus 1,074. To see this for a normal value, write the significand as an integer and shift by its exponent minus 52. The smallest normal exponent is minus 1,022, so the smallest such scale is minus 1,074. Subnormal values already have that scale by definition.

The magnitude of a finite input is strictly below 2 to the power 1,024. In units of 2 to the power minus 1,074, its integer coefficient is smaller than 2 to the power 2,098. Products are multiples of 2 to the power minus 2,148 and their integer coefficients are strictly below 2 to the power 4,196 in absolute value. A sum of at most 64 such products is bounded by the number of products times that coefficient bound. It therefore needs at most 4,202 bits. This covers every partial sum as well as the result. The separate absolute-error subtraction adds at most one more coefficient of that size and still fits the chosen precision. The MPFR exponent range also covers the operands, products and sums in this experiment.

Lean's [`productCoefficientBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L127), [`sumAbsBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L114), [`referencePrecision`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L137) and [`errorPrecision`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L147) prove the integer estimates from their explicit hypotheses. The conversion from binary64 storage to a coefficient is explained above and exercised by the two references. Lean does not verify the GMP or MPFR library implementations.

## Lab 2 · Identify the source of a zero

Take the input pair 1 + 2 to the power minus 27 and 1 minus 2 to the power minus 27, then add the second product negative one. Work out the exact dot product and the exact sum of the rounded products. Can a different accumulation order recover the exact value?

Solution. Expanding the first multiplication gives one minus 2 to the power minus 54. Just below one, the representable gap is 2 to the power minus 53. The product is exactly at the midpoint and rounds to one. Adding negative one produces zero. The exact dot product is negative 2 to the power minus 54 and the exact sum of the rounded products is zero. Every tested reducer sees the same two rounded terms and reports zero. The C and Julia programs preserve this distinction in separate CSV columns. The product-tie fixture, rational test and Lean [`productTie`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L104) show both the multiplication identity and the rounding of the scaled integer coefficient.

# Chapter 3 · Four ways to accumulate the same products

Forward and reverse accumulation are the ordinary single-accumulator loops. Both take linear work and have a linear sequence of dependent additions. Both are easy to stream in the direction they traverse. Pairwise accumulation splits the list at its midpoint recursively, then adds the two results. It performs linear work with logarithmic depth in the corresponding dependency tree and uses a logarithmic recursion stack on a sequential machine. Smaller tree depth does not guarantee the smallest error for each individual sequence.

Neumaier accumulation uses a second variable. Call the rounded update next and the previous total t. If the old total is larger in magnitude than the new term x, compute the local residual in the order (t minus next) plus x. If the new term is larger, use (x minus next) plus t. The correction variable accumulates these local residuals. Return next plus the accumulated correction after visiting all products. The contribution of the residual can compensate for information that disappeared during a rounded addition. The algorithm uses linear work and constant auxiliary storage for the summation state, with more scalar operations for each term than the simple loop.

If there were no rounding in the residual operations, adding the local residual back to next would recover t plus x in either branch. The proof is arithmetic cancellation, formalized in [`recoverResidual`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L72). In the actual algorithm the residual computation and the correction sum also use binary64. The identity explains why the algorithm is designed that way. It does not imply universal exactness. The fixture tests show where the implementation helped in this experiment.

The implementation stores the rounded products in a separate vector to give every strategy the same input stream. That choice uses linear storage for all four methods in this lab, independent of the reducer's own scratch requirements. A fused multiply-add implementation would answer a different experimental question because it would combine multiplication and addition with a single final rounding. An optimized library call may use its own blocking and vector-width choices. Here C is built with contraction disabled and without fast-math. Julia uses elementary Float64 operations without reassociation macros or calls to BLAS.

## Lab 3 · Predict a balanced tree that loses

Take M, 1, negative M and 1, with M equal to 2 to the power 53. Split into contiguous pairs and add each before combining. Compare the answer with a reversed linear sum. Which method appears better on this one input, and why is that a limited conclusion?

Solution. The left pair rounds from M + 1 to M. The right pair gives negative M + 1 exactly. The pairwise result is one while the exact sum is two. The reverse loop adds negative M to the last one exactly, then adds the other one to reach negative M + 2. The final addition of M gives two. The C and Julia four-block rows record these results. Lean's [`balancedTreeCanLose`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L94) evaluates each strategy in the local model. The result depends on where the cancellation appears in each reduction tree.

# Chapter 4 · Treat zero and underflow as scientific cases

Cancellation occurs when opposite-signed contributions nearly cancel. A small true dot product can be sensitive to tiny absolute changes. For a nonzero result the ratio of the sum of absolute products to the absolute dot product is a useful conditioning indicator. When the exact result is zero the indicator is undefined. Relative error then has the same problem. Record absolute error and exact equality first, and decide separately whether a scaled error is meaningful for an application.

The zero-reference fixture has products M, 1, negative M and negative 1. The forward loop returns negative one and the reverse loop returns one. Pairwise and Neumaier return zero. The sign of the error and two different final bit patterns matter if a user would branch on the sign. A summary listing only the number of nonzero results would hide that information.

Subnormals give an independent boundary test. The smallest positive binary64 value is one quantum of 2 to the power minus 1,074. Two such positive products and one negative give a positive quantum. All four methods preserve that result under the tested mode. The product of two smallest subnormals is one quantum of 2 to the power minus 2,148. The binary64 product rounds all the way to zero, but both references preserve the exact value. Lean's [`subnormalQuantum`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L111) handles the exact additions in quantum units. [`minimalProductUnderflows`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L109) rounds the product coefficient on the binary64 subnormal grid.

## Lab 4 · Decide when a metric is undefined

Use the zero-reference fixture to compute the two linear absolute errors and explain what to report for relative error. Then compare the subnormal fixture with the product-underflow fixture. Do both cases lose all information before accumulation?

Solution. The two linear absolute errors are each one, while their signed deviations are minus one and plus one. Relative error against zero is undefined. In the subnormal fixture each product is representable and the sum remains one quantum. In the product-underflow fixture its sole product becomes binary64 zero even though the exact reference remains nonzero. The C and Julia outputs preserve the exact rationals for both cases, and the Python oracle checks the two smallest-quantum calculations. Lean's [`zeroReference`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L99), [`subnormalQuantum`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L111) and [`minimalProductUnderflows`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L109) are the mathematical checks.

# Chapter 5 · Make comparisons people can reproduce

The case stream has 34 vectors, including cases with one and 64 terms. It uses three fields per row: a case name and two sixteen-digit lowercase hexadecimal encodings. A contiguous block of rows bearing the same name is one dot product. The experiment rejects nonfinite inputs, accidental extra columns, zero-length data, too many terms, product overflow and nonfinite reduction outputs. A failing run exits nonzero, and its partial output should be discarded.

The two CSVs match byte for byte across 136 method-and-fixture rows. A third, Python rational oracle checks both reference columns and all absolute errors from the recorded output bits. C builds at optimization levels zero and two also agree when both keep the stated floating-point flags. Nine negative inputs fail in both implementations. The executable and library versions, machine architecture and hashes are in evidence. These are recorded CPU executions. This lab has no timing or throughput experiment.

On these 34 preselected vectors the counts of exact results are 12 for forward, 17 for reverse, 16 for pairwise and 32 for Neumaier. The two common failures come from product rounding in the product-tie and product-underflow fixtures. These counts describe the chosen corpus, which intentionally overrepresents cancellation and boundary cases. There is no random population or model from which to infer method rankings or a confidence interval across numerical workloads. Error magnitudes, signs, and causes explain more than a single headline count.

The Lean model covers exact dot-product concatenation, the coefficient estimates and the modeled rounding examples. Its integer rounding map uses a local range, with separate grid models near one and near zero. The experiment gives concrete correspondence evidence for the machine results. A general refinement of either implementation to an IEEE machine semantics, including all exponents, all rounding modes, and exception behavior, remains open in this lab.

## Lab 5 · Plan a replication with a new reduction tree

Suppose you are testing a threaded reduction claimed to return the same bit pattern for all legal block sizes. Form a hypothesis that the included inputs can challenge. State exactly what data you would preserve if the first counterexample appears.

Solution. Fix one input file, including its raw operand bits, and one policy for product rounding and final format. Require that every allowed block partition produce the same returned words for every fixture. Compare each partition against the same exact dot and the same exact rounded-product sum. A differing returned word for the same fixture falsifies the claim even if both outputs have the same absolute error. Preserve the two partitions, intermediate rounded block sums, final bits, flags, versions and both references. [`exactDotAppend`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L12) proves that exact summation is insensitive to splitting a list into two segments. [`balancedTreeCanLose`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01M-the-shape-of-a-number/lean/DotProof.lean#L94) supplies a small finite-precision counterexample to transferring that property without qualification. The provided pairwise, forward and reverse implementations are executable examples of changing the tree while retaining one product stream.

# Reproduce the edition

Build the C runner with GCC 14.2.0 and GMP 6.3.0. Run the Julia script with Julia 1.12.5, whose recorded MPFR version is 4.2.2. The README records exact commands for both implementations and the independent oracle. It also gives the Lean and Verso build entry points. The reference CSVs contain unsigned hexadecimal output bits and exact fractions. The code in the two primary languages solves all of the supplied numerical experiments. Python only generates fixtures and checks the evidence.

# Primary references

[IEEE 754-2019](https://standards.ieee.org/ieee/754/6210/) specifies floating-point formats and operations. [Nicholas Higham, The Accuracy of Floating Point Summation, 1993](https://nhigham.com/wp-content/uploads/2023/10/high93s.pdf) studies the effect of summation algorithms on error. [Arnold Neumaier, Rundungsfehleranalyse einiger Verfahren zur Summation endlicher Summen, 1974](https://doi.org/10.1002/zamm.19740540106) presents compensated summation in its rounding-error analysis. [GCC 14.2 optimization options](https://gcc.gnu.org/onlinedocs/gcc-14.2.0/gcc/Optimize-Options.html) defines contraction and fast-math controls. [GMP 6.3.0, Rational Number Functions](https://gmplib.org/manual/Rational-Number-Functions.html) and [MPFR 4.2.2](https://www.mpfr.org/mpfr-current/mpfr.html) describe the reference operations. [Julia 1.12 numerical types](https://docs.julialang.org/en/v1.12/base/numbers/) documents Float64 and BigFloat. [Lean 4.19 language reference](https://lean-lang.org/doc/reference/4.19.0/) documents the tool used to check the proofs.
