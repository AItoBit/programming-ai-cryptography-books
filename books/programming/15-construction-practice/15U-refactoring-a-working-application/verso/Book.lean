import VersoManual
open Verso.Genre Manual

#doc (Manual) "Refactoring a Working Application" =>
%%%
authors := ["AItoBit"]
%%%

# Establish behavior before making edits

An invoice routine contains a subtotal loop, a discount formula, a tax formula and response construction. Each step is short. Their order still matters. Moving discount rounding into the line loop looks like a local cleanup, but it can change the amount billed. This book freezes a working version, extracts an operation at a time, and runs the same ledger through Python and PHP after every change. You need loops, functions, JSON and integer arithmetic in one of the two languages.

The input is an object with a list of quantity and price pairs, a discount rate and a tax rate. Quantities are integers from zero to one hundred. Prices are cents from zero to one hundred thousand per unit. There may be at most fifty lines. Rates are integers from zero to ten thousand basis points. An empty list is a valid invoice. Unknown fields, malformed inputs and out-of-range quantities are rejected. The validation contract is shared by all three implementations of the routine in each language.

# Trace the money with integer arithmetic

Multiply a line quantity by its unit cents. Sum those products to get gross. Multiply gross by the discount basis points, add five thousand, then divide by ten thousand with an integer quotient. The added five thousand implements half-up rounding on nonnegative amounts. Subtract the resulting discount from gross. Apply the same rounded percentage to that net amount for tax. Add tax to net for the final total.

For two lines of one cent with a fifty percent discount, aggregate gross is two cents. Applying the discount once yields one cent. If you round a half cent on each line and then sum, the total discount is two cents. The final invoice would change. Retain this case specifically to expose moving the rounding boundary. Tests that use only prices divisible by every rate denominator cannot detect the defect.

The largest gross is fifty times one hundred times one hundred thousand cents. A percentage numerator is at most that number times ten thousand plus the rounding offset. Both fit in 64-bit PHP arithmetic on the stated platform, and Python's native integers represent them exactly. Type checks refuse boolean quantities even though their representation in some languages makes them easy to confuse with integers. Floating-point prices and negative credits call for an additional contract and are outside this project.

# Extract the subtotal without moving policy

The frozen version uses an explicit loop to compute gross before applying discounts. The first extraction names the subtotal operation and delegates the line products and sum to it. Keep the old discount and tax expressions in the caller. After running the fixture corpus, extract the shared rounded percentage into its own operation. The final invoice first calculates gross, then discount, then tax on the discounted value. The separate operations name decisions and make their safe reuse easier to review.

Each stage returns gross, discount, tax and total. Comparing the intermediate values guards against a compensating error in two calculations that happens to preserve the final number. The fixture driver serializes inputs once, feeds exactly the same JSON lines to each stage, and records the entire response including explicit rejection. It computes a baseline expectation with decimal arithmetic and explicit half-up quantization. That independent path shares the policy, not the integer rounding formula used by the applications.

For n valid lines the routine processes each line once and uses linear work. The parsed invoice requires linear storage. The subtotal uses native sum operations and line representations sized by the validated input. PHP rejects 32-bit integer platforms at entry. Because both versions accept a bounded input, the experiment measures exact correspondence and does not infer runtime speedups from moving expressions between functions.

# Explain what the proofs cover

The Lean declaration `gross_append` proves that taking the subtotal of concatenated lists equals adding their subtotals. Its proof uses induction on the first list. The empty list contributes zero, and placing one item at the head contributes its product on each side. Associativity lets us apply the induction hypothesis to the tail. This law describes gross only. It does not allow splitting percentage rounding into one computation per line.

`totals_preserved` establishes equality of the two arithmetic expressions after unfolding their definitions. The theorem is over exact natural numbers and a fixed policy. The executable tests separately check parsing, PHP and Python interfaces and rounded intermediate fields. `bounded_discount` proves that no more than gross is removed for an admitted rate. From the rate bound, the scaled numerator before rounding is at most gross times ten thousand. After adding five thousand it is strictly below the next integer threshold, so the quotient is at most gross.

`exact_half` and `aggregate_rounding_differs` give the simplest counterexamples to accidental round-down and per-line rounding. `empty_total` establishes the zero-invoice expectation and `full_discount` verifies the zero-net behavior. The metadata and arithmetic proofs are different kinds of evidence. A parsed invoice may still violate an unmodeled external contract such as currency or tax jurisdiction, which neither the model nor the fixture establishes.

# Run and inspect the laboratory

Run `bash code/check.sh` with Python 3.12 and 64-bit PHP. Read the stage transcripts in `evidence/transcript.csv`. Every row includes the language, extraction stage, fixture name and actual accepted or rejected response. The corpus contains manually selected boundary cases and a finite generated family that varies price, discount and tax. It tests an invalid encoding as well as invalid values. Because this is a fixed corpus, a passing test supplies neither a statistical error rate nor general compiler-correctness evidence.

## Exercises

**Subtotal.** Split a list of three items into two groups. Add the group subtotals and compare with the subtotal of the original invoice.

**Counterexample.** Select a small input for which per-line discount rounding differs from rounding the invoice subtotal once.

**Empty and full.** Predict the accepted response for an empty list, and then for a nonempty invoice with a full discount and positive tax.

**Contract changes.** Explain why accepting boolean quantities or negative credits would require an explicit policy review before refactoring.

## Solutions

**Subtotal.** Multiply quantity by price on every line and add the results. The grouping changes the parentheses, not the terms. `gross_append` proves the equality. All executable stages exercise the same subtotal rule.

**Counterexample.** Use two one-cent lines at a 50 percent discount. Aggregate rounding gives one cent. Per-line rounding gives two. The harness checks these distinct values and `aggregate_rounding_differs` proves the same witness.

**Empty and full.** An empty list returns gross, discount, tax and total all equal to zero. With a full discount, gross and discount coincide, so tax and total are zero. The corresponding fixtures run on both implementations, and the Lean model verifies both examples.

**Contract changes.** A boolean has no declared quantity meaning here. Credits require a decision on the sign of the basis-point numerator and on half cases below zero. The guard deliberately rejects the first example and negative quantities. The named arithmetic functions can be reused only after new rounding and validation semantics have been stated and tested.

# Research question

Which small fixture family detects all independent mutations of the invoice formulas used in this chapter? Freeze a set of mutations that change rounding, operand, evaluation order and application base. Compare full response checks with final-total-only checks using a held-out range of valid inputs. Any mutant that survives both would refute the claim that the selected corpus provides adequate discrimination for those mutations. Record surviving cases and extend the proof scope separately from the finite fixture.
