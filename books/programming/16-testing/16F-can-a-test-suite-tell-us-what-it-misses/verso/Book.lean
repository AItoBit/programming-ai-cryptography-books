import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can a Test Suite Tell Us What It Misses?" =>
%%%
authors := ["AItoBit"]
%%%

# Put a distribution behind missing behavior

A test suite executes a sensor normalizer on seven inputs. Its tests pass. Four branches have representative examples, and the report lists the two untouched branches. Does that say whether a future input is likely to exercise missing behavior? It depends on how inputs arrive. It also depends on whether the branch label is detailed enough to distinguish important cases. This book turns the question into a small forecast, then compares that forecast with deliberately withheld changes.

You need conditional expressions, discrete probabilities and a basic ability to read Rust or Python. Rust produces executable observations for a bounded integer input domain. Python defines two workload models and verifies the outputs against an independent implementation. Lean proves a finite counting bound under explicit conditions. The study estimates a probability conditional on each workload, rather than a property of all future uses of this program.

# Trace the domain and the suite

Take integer readings from negative 120 through positive 120. The low band from negative 120 to negative 100 has output negative 100. The next band up to negative one returns its argument. Zero is a separate label and returns zero. Inputs from one to nine are doubled. Inputs from ten to 99 add ten. Inputs from 100 upwards produce 120. The label identifies which branch made that decision. For the experiment, a changed numerical value is a behavioral difference, even if its label is unchanged.

The initial suite contains negative 19, negative one, zero, one, nine, ten and 42. It covers the negative, zero, small and middle bands. It misses both tails, which contain 21 readings each. If all 241 values have the same probability, the exact missing-label mass is 42 over 241. This is larger than zero although the suite passes. Merely dividing two missing labels by six labels would assume all bands are equally likely. Their unequal widths make that assumption wrong on a uniform input domain.

The covered small band illustrates a different concern. Reading one passes through the same branch as reading five. A bug affecting only reading five can survive the initial suite. Under the label scheme, one and five are indistinguishable for coverage purposes. A branch coverage percentage cannot describe where within that branch the suite has probed.

# Run independent forecasts

The uniform generator gives every admissible integer the same mass. The second generator flips a fair bit and then either draws uniformly or samples a 15-value boundary list uniformly. The boundary list contains seven missing-band inputs. Under this design the exact missing mass is the average of 42 over 241 and seven over fifteen. Each design has its own fixed forecast seed and an independently seeded validation stream. Use the same per-stream sample count. Archive the seeds and distinguish the population defined by the generator from what the pseudorandom sample actually produced.

Evaluate the initial tests in baseline mode. Save the covered labels and estimate missing mass by the proportion of sampled readings whose labels lie outside that set. The Python implementation independently enumerates the exact design mass. It records the sample count, estimate and a Wilson interval. For Bernoulli observations generated independently within the design, this interval handles finite-sample uncertainty more sensibly than a symmetric interval that could extend below zero. It does not quantify uncertainty in whether either workload represents the real world. The exact martingale or production sampling assumptions needed for broader inference are absent here.

Stop the forecast phase before running the change programs. The forecast file contains no observations from the changes. The validation phase then uses its own samples and also enumerates the full finite input range. That enumeration gives exact consequences under the two workloads and helps identify sample variability. Cases are synthetic. The person constructing them is not blinded to program behavior, even though the executable maintains the phase boundary.

# Evaluate the forecast on withheld changes

The first two changes perturb outputs in the low and high bands respectively. Neither band is tested, so both changes escape the suite. The third change affects the single input five. It also escapes, despite lying in a covered band. The fourth affects reading 42 and is detected by the original suite. The report therefore gives it zero escaped mass, even if the same variant would change a future reading of 42. Detection by the suite and impact on a future input are separate observations.

When a change affects only inputs in missing labels, every affected input is counted among the missing-label events. Hence its mass cannot exceed the overall missing-label mass. Adding the first and second tail effects recovers the full missing-label set because the bands are disjoint. A point change inside a covered band violates the condition. The missing-label estimate cannot be used as a total upper bound for arbitrary escaped defects. That limitation is visible when the two tails and the point change are present together.

The boundary generator emphasizes the point change because its hand-selected list includes five. An input distribution that concentrates near the threshold can be useful for finding rare numerical or control-flow problems. It also distorts the frequency relative to a uniform or field distribution. Our report presents both estimates and their exact design masses rather than averaging incompatible workloads. A separate study could choose a field model and stratify draws to reduce uncertainty while preserving that target mass.

# Prove the implication that the estimate needs

In `lean/Coverage.lean`, `count_subset` says that if each affected input implies a missing label, counting affected inputs gives no more than counting inputs with missing labels on the same finite list. The empty list contributes zero on both sides. For a nonempty list, assume the inequality for the tail. If the current input is affected, both counts increase by one. Otherwise the affected count stays fixed and the missing count either stays fixed or grows. This proves the inequality under the stated containment hypothesis. Division by a shared positive sample size preserves the ordering. The theorem compares list counts and makes no probabilistic claim.

The declarations `exact_bands` and `unseen_endpoint` verify the boundary labels and the two missed endpoints. `pinhole_escape` establishes that the point five is affected under its model, belongs to a covered label and does not affect any existing test. `known_detection` records the converse for the change at 42. The mathematical case checks concern exact integer and list models. Execution of the native implementation and the independent Python reference checks that their finite observations agree.

The normalizer compares a fixed number of thresholds and uses constant work per input. In a general implementation with b labels, a set of covered labels can be built in time proportional to the test suite size. Once built, scoring n draws takes linear work in n given constant-time membership. The benchmark performs no speed measurement. It addresses detection and uncertainty under the two artificial designs.

# Exercises

**Count the missing part.** Compute the exact missing count and uniform missing mass. Check the labels at negative 100 and 100 with the executable evidence.

**Choose a workload.** Calculate how the boundary mixture changes the forecast. Explain why its mass can be larger than the uniform mass with an identical test suite.

**Find two different escapes.** Predict the result for the tail change at negative 100 and for the point change at five. Contrast both with the change at 42.

# Worked solutions

**Count the missing part.** Both inclusive tail bands have 21 readings. The uniform fraction is 42 over 241. The Rust edge cases and Python complete-domain report recover both labels. Lean's `uncovered_tail_count` computes the cardinality from the inclusive endpoints, and `unseen_endpoint` checks that the labels are missing from the constructed suite.

**Choose a workload.** The mixture puts half its weight on the original domain and half on a list where seven of fifteen entries reach a missing label. The resulting mass is about 0.320, versus about 0.174 for uniform draws. Python checks both exact fractions and assesses the sampled forecasts. The Lean declaration `exact_workload_mixture` computes the numerator and denominator of the mixture and compares the two positive-denominator fractions by cross multiplication. The finite counting theorem supplies the inequality for any contained affected set under either workload.

**Find two different escapes.** The low-tail change modifies the output at negative 100 and the tail is absent from the suite. The point change at five modifies its value, but its small-band label already occurred. Reading 42 belongs to the initial suite, so the fourth change is detected. `pinhole_escape` and `known_detection` verify the point cases. The Rust program and Python checks publish the exact effects and the escaped frequencies separately.

# Test a sharper coverage model

Would splitting an existing band around critical readings predict more escaped changes under a fixed test budget? Decide how to split labels before examining a new held-out collection of changes. Compare both schemes on the same workload and count false reassurance and extra probes. A new within-label escape at the same rate under the finer scheme would refute the claim of an improvement for that change family. Under a shifted workload, redo the mass calculation rather than reusing estimates from an older generator.

Run `bash code/check.sh` to reproduce the Rust and Python observations. The `evidence` directory contains both designs, the complete domain and the held-out comparison. The [Rust testing documentation](https://doc.rust-lang.org/book/ch11-00-testing.html) describes the native test executable, and [Python's random module](https://docs.python.org/3.12/library/random.html) documents the seeded generator used by the harness.
