import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can a Language Guide Test Itself?" =>
%%%
authors := ["AItoBit"]
%%%

# When examples become a regression suite

A technical guide says that seven divided by three gives two. Four implementation teams test that example after an upgrade and all see two. An application still starts producing different balances because the guide omitted negative inputs. The example covered one observation of a larger contract. This book makes that contract executable and tests whether one unchanged guide can catch deliberately chosen changes across Python, D, Nim and Crystal. You need integer arithmetic, basic statements in one of the four languages and a shell for the experiment.

The guide is structured data. Each example supplies an ID, two operands and the expected output. The generator expands those fields into executable examples and preserves their order. An independent lab driver collects the actual values, compares them with the guide and records every mismatch. The generated examples and the observation table are retained together so a reader can trace a failed contract to the program that produced it.

# State the contract before encoding it

Our baseline defines division on signed decimal integers whose magnitudes are at most ten thousand. On a nonzero divisor, divide the absolute magnitudes and truncate to a whole quotient, then restore the sign. A zero divisor produces the text undefined. This vocabulary defines a teaching library distributed in four ports. The behavior is explicit even when the host language's built-in integer division or zero-divisor error would differ.

For minus seven divided by three, divide seven by three to obtain two with remainder one. Restore the sign to obtain minus two. A floor implementation moves one more step downward when the signed quotient is negative and the calculation has a nonzero remainder. An exact division such as minus six divided by three returns minus two under either policy. A test suite needs both a witness which distinguishes the rules and a control which stays fixed.

The four backends use nonnegative division to calculate magnitudes. In Python and Crystal the implementation uses double slash, in D division of positive integers, and in Nim the div operator. Compute the magnitude first so the common code-generation contract does not inherit four separate negative-division conventions. Zero is handled before dividing. This order also makes the zero case a small test for accidental dependence on a runtime exception.

# Keep the source of expectations independent

An expected value should come from the guide's declared behavior. Computing expected outputs with the same backend you are testing can make both change together. This project stores literal expected values in `data/guide.json`. The generator serializes only validated IDs, small integers and an enumerated behavior setting. Validation rejects duplicates, unsupported schema revisions and version labels that cannot safely name an output file. It emits only a small fixed source template per language.

For n examples, code generation and result comparison are linear in the size of the example data and response. The compiler processes n generated statements in each language. Its compile time and optimization costs are separate from the generator's linear traversal. Run one generated file per language and version to share compiler setup within an experiment cell. Stable row order simplifies audit. If order independence is a requirement, compare by ID and separately assert completeness and uniqueness.

In the model, `report` maps a behavior setting and operands to an optional integer. The missing result corresponds to undefined. `negative_witness` and `zero_witness` prove the distinguishing examples. `exact_control` checks a stable case. For the executable comparison, the driver requires one response per declared ID before looking at changed values. This prevents a candidate that omits every difficult case from scoring as compatible. The Lean model states arithmetic and fixture-level conclusions. Native compilers and the code generator are checked by executable comparisons on this corpus.

# Version the thing the guide describes

The original lab release is version 1.0. Release 1.1 preserves the declared observations. Release 2.0 replaces truncation with flooring on negative inexact quotients. Release 2.1 is an alternative candidate that retains the baseline quotient rule and returns zero for a zero divisor. Treat the three candidates as independent comparisons against 1.0. The last candidate is an alternative experiment arm even though its label follows the flooring candidate. The version numbers refer to the lab library, while the compiler versions are separately recorded.

Keep the examples, expected results and emitters fixed for every candidate. Compare the number of flagged candidates and the IDs they change. In the declared sample, flooring changes negative, negative-divisor and int-bound. The zero policy changes zero-divisor. The compatibility control should have no differences. Lean proves the model counts in `floor_upgrade`, `zero_upgrade` and `compatible_upgrade`. These proofs depend on the defined cases. They do not calculate detection rates for arbitrary real upstream releases.

The experiment's denominator is three candidate upgrades per language. There are two deliberately behavior-changing candidates and one preserving control. Report detection over all three and sensitivity over the two changed candidates. Distinguish the two numbers. A suite that flags every upgrade detects the changed examples but gives a false alarm on the control. A suite with positive inputs only could pass all upgrades and miss both changes. The checks depend on case selection and on the scope of the library contract.

# Reproduce the comparison

Run `bash code/check.sh`. Inspect the generated examples and `evidence/results.csv`. One row identifies a language, version, case, expected value and actual value. `evidence/verdicts.csv` records the changed IDs. Require exact equality for the compatible release and retain the differences for changed releases rather than rewriting the expectation file. The three malformed-guide controls run before generation. Check the underlying logs and version banners before attributing a discrepancy to a specific component.

## Exercises

**A.** Identify a negative input that distinguishes flooring and truncation, and an exact input that remains equal. Explain why both belong in the corpus.

**B.** Add a negative divisor example. Predict its behavior in the baseline, floor and zero-policy candidates.

**C.** Remove the zero-divisor case on paper and predict what the suite would miss. Explain how the complete-response check differs from coverage.

**D.** Treat the compatibility upgrade as a negative control. Compute the detection count among all upgrades and sensitivity among the changed upgrades.

## Solutions

**A.** Minus seven divided by three gives minus two under truncation and minus three under flooring. Minus six divided by three gives minus two in both. The supplied executable cases and `negative_witness` and `exact_control` make both aspects inspectable.

**B.** Seven divided by minus three produces minus two under baseline and the zero-policy candidate, and minus three under flooring. The negative-divisor fixture drives this exact comparison across all four implementations.

**C.** Without the zero-divisor case, the zero policy has no witness in the remaining set. The completeness check can still confirm that all declared rows appeared. The `zero_witness` theorem explains the difference that this edited set would lose.

**D.** Two of three candidates are flagged; both changed candidates have witnesses and the control has none. The CSV records exact cases, and the proof library evaluates the three change counts. A general confidence claim would require a new sample.

# Research question

Can an unchanged guide detect meaningful changes in upstream library releases? Take a held-out set of release pairs with independently labelled semantic changes, including unchanged behaviors and unmentioned changes. Freeze one guide before testing. Estimate sensitivity and false alarms with a stated sampling method and publish cases that pass despite documented changes. If a guide with boundary cases consistently misses the same documented changes as a positive-only guide, the hypothesis that these examples improve coverage fails for that set. The present local release experiment supplies a controlled baseline for that later question.
