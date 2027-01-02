import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can Comments Track Changing Code?" =>
%%%
authors := ["AItoBit"]
%%%

# When an example outlives its implementation

A guide says a function keeps an integer inside an inclusive interval. It shows one call returning the upper bound. A maintainer changes that boundary by one and updates the implementation without updating the prose. Can the example warn them? Later, a writer changes a sentence about intervals with one point while leaving the examples alone. The same tool sees a different problem. This book turns both cases into a small, versioned experiment. You need basic Python and enough Git to read a commit's two file versions.

The project uses a single operation called clamp. For an ordered pair of endpoints, the result is the input whenever it lies in the interval, the lower endpoint below it and the upper endpoint above it. When lower exceeds upper, Python raises a descriptive exception. The guide describes inclusive bounds and has a prompt and its expected output. Every version contains both the program and the guide, so the experiment always tests claims and code from the same revision.

# Choose the observation and the benchmark

The baseline example clamps eight between one and three. Since eight exceeds three, the result is three. A version that accidentally uses the upper endpoint minus one returns two. A reader can spot the discrepancy without executing the detector. The table of readings records the relevant claim, the concrete observation and a disagreement label. Each label was determined by inspecting its fixture and tracing the operation. The harness generates the alerts before it loads the reading table. This avoids defining what counts as a wrong statement by asking whether the detector fired.

We give the reading a numeric rubric: different spellings of the same integer are equivalent unless the guide promises an output format. The alert uses exact doctest output under its default comparison settings. If the example says 03 and the interpreter displays 3, the example fails. In this experiment the numeric reading considers that case correct. A style guide that promises two-digit formatting could reasonably count it differently. In a larger study, the rubric should be decided before reviewing results.

# Pin the example to the same Git tree

The fixture contains seven successive versions of the source and guide. The lab imports them to an empty Git repository and uses a fixed author and synthetic date for each commit. Each revision is a real Git object. The resulting report contains its object identifier. When running an example the driver reads the program and guide from that identifier with git show. Scanning the current working tree would conflate a later code fix with an earlier documentation issue. A test's claim thus belongs to both a path and a commit.

For each revision, the driver executes the trusted fixture source in a fresh Python namespace and uses doctest to read and run examples in the guide. No example is itself silently treated as successful if none exist. That case raises an explicit coverage error. For this small corpus, reading and extracting documents takes work proportional to the total bytes retrieved, plus the cost of the example executions and Git operations. The driver retains one diagnostic per snapshot and the summary is linear in the number of revisions. These are cost bounds at the lab scale without a claim about repository throughput.

Only authored fixtures are loaded as Python. A production system that evaluates untrusted repository content would require its own isolation policy, execution budget and dependency rules. The experiment holds all other inputs fixed and compares only the selected versions. Its report distinguishes the code-source snapshot, the example failure and the separately derived prose judgment.

# Read the four outcomes

The upper-bound regression is a true alert. Its linked example expects three but receives two. The repair restores the expected result. The next writer says that equal bounds are forbidden and does not change the example. The call shown still passes. A direct trace at equal bounds returns their common value, revealing a false negative relative to the reader's judgment. In the next revision an explicit example tests the new claim and turns the silent mismatch into a true alert. The implementation still accepts that input.

The presentation revision fixes the misleading prose and changes the printed expected result to 03. The test emits a false alert under the numeric rubric. The final revision restores unambiguous formatting and keeps an explicit passing singleton example. The observed classification table has two true alerts, one false alert, one missed disagreement and three correct quiet revisions. Each row counts once even when a snapshot has two examples. In contrast, a total of failed examples uses the example as its observation unit and must not be used to compute the revision-level table.

This fixture set is intentionally constructed to expose mechanisms. Revisions share parents, the changes are selected by the author, and source and narrative cover only one function. Ratios computed on the table describe seven versions. They do not support a confidence interval or a prevalence estimate for real documentation drift.

# Model the detector's evidence in Lean

In `lean/Drift.lean`, clamp on natural numbers takes the minimum of the input and the upper endpoint, then takes the maximum with the lower endpoint. If the input exceeds the upper endpoint, the inner minimum equals that endpoint. Since the lower endpoint is no larger, the outer maximum also equals the upper endpoint. `above_upper` states both hypotheses. For equal endpoints, the inner result is at most the shared boundary. The outer maximum therefore always equals that boundary, as shown by `singleton_interval`.

The model's `alert_spec` says comparison signals precisely unequal display strings. It is silent about the truth of sentences the test never executes. In the classification model, each pair of Boolean observations increments exactly one of four counts. Addition preserves the sum of those counts. Induction on the list gives `every_case_counted`. These results relate the specific mathematical contract to the fixture and audit the aggregation rule. Compiled proofs do not establish general Python interpreter or Git behavior. The native test separately exercises both.

# Laboratory, exercises and solutions

Run `bash code/check.sh`. The program logs Python and Git versions and saves the exact diagnostic strings and the seven observed classifications. A reproducible check compares both the artifact rows and the aggregate counts. To inspect the original versioned files directly, execute `git show` with the printed object ID in a history built by `make_history`. The command wrapper uses a fresh temporary directory.

**Follow the upper limit.** Predict the expected display and the mutated display for the example at eight. Which half of the expression changed? **Solution.** Only the cap moved down by one, from three to two. The test already reaches the cap and detects the mutation. The executable solution checks the exact diff, and `upper_witness` computes the two numbers.

**Expose an unobserved claim.** What test can turn the equal-bounds disagreement into a reproducible alarm? **Solution.** Clamp the value two between two and two and expect the exception claimed in the guide. The implementation returns two, so doctest fails the additional example. The solution checks both the earlier no-alert record and the later failing one. In Lean, `hidden_claim` contrasts the unchanged upper example with the unobserved singleton claim.

**Choose a comparison policy.** Classify the alert for a display of 3 when the guide shows 03. **Solution.** The strings differ and the parsed integers agree. Under the stated numeric rubric it is a false alert. Under a display contract it would be a genuine discrepancy. `presentation_witness` proves the two forms of comparison, and the Python solution checks both against Git's presentation revision.

**Count the units.** Assemble the confusion table and confirm how many revisions it covers. **Solution.** In order the seven labels are quiet, true alert, quiet, miss, true alert, false alert and quiet. The native solution checks the per-revision list and prints the grouped table. `complete_tally` gives the model's exact counts, and `every_case_counted` ensures no revision disappears through aggregation.

# Test how far the rule travels

Does attaching a boundary example to each testable claim reduce missed disagreements at a comparable alert budget? Compare the exact-output detector with one that parses numeric results, using held-out edits from independently selected histories. Have readers label claims before seeing detector output, and record disagreements between readers explicitly. Group observations by project and change episode, since nearby commits can share the same error. A detector that removes formatting alerts but misses an agreed numeric change would refute a claim of unqualified improvement.

The [Python 3.12 doctest reference](https://docs.python.org/3.12/library/doctest.html) specifies the example and exception syntax. The [Git show 2.43.0 manual](https://git-scm.com/docs/git-show/2.43.0) describes revision-qualified object reads. The project demonstrates a causal mechanism in a controlled case rather than estimating its frequency in external codebases. The experiment archive, versioned bibliography and Lean audit are available alongside the book.
