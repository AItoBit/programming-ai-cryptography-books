import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can CI Learn Which Tests to Run?" =>
%%%
authors := ["AItoBit"]
%%%

# Define a miss before choosing tests

A continuously tested program has a numerical function, a text function and a small smoke test. Running all three checks for every edit is easy to reason about. In a large repository the cost could make feedback slow. A test selector trades some of that cost for a risk of missing a failure. This chapter builds a chronological replay to measure that trade-off, using Python for execution and SQLite for the rule and the score.

You need functions, version-control basics and SQL joins. A missed failure here is a specific pair of revision and test. The full suite reports a failure at that revision, and the policy omitted that test. An omitted test whose output would have passed does not count as a miss. An infrastructure exception is a failed run rather than a test's expected failure label. These definitions preserve the distinction between evidence gathered, evidence omitted and an invalid measurement.

# Construct a history we can inspect

The numerical feature doubles integers. The label feature strips surrounding spaces and delegates decoration to a shared helper. A smoke case verifies that the public functions can be loaded. The four training edits each change one path. One introduced numerical defect and one introduced label defect are then repaired. As a result the training table associates the arithmetic file with the numeric test and the label file with the label test. The shared helper has no training edit.

Create actual Git commits with fixed timestamps from the versioned synthetic edit script. Verify the changed path from Git's own diff and run tests against each archived tree. This makes the boundary between observations explicit. A mutable checkout could leak a later fix into an earlier evaluation, and a random split of chronological events could teach a selector about changes from its future. We freeze the first four commits for training and use the following six for replay. No replay outcome is inserted into the training table.

The test subprocess prints pass or fail under an explicitly selected fixture test. The harness aborts on process errors, import failures and malformed output. Full and selected replay runs invoke the same actual test programs against the same immutable Git tree. Before ranking a smaller set, check that any selected case matches its full-suite observation. Disagreement on a selected case would make the counterfactual about omission invalid.

# Compare a narrow policy with a fallback

The narrow policy always runs smoke. It adds any case that has previously failed when this path changed. The rule is intentionally a small SQL join, so each selection can be traced to a prior observed positive association. Absence of an association can mean irrelevance, insufficient history or a change in behavior. Treating it as a proof of irrelevance would be unsafe.

The fallback policy makes the same narrow choice for paths seen during training. For a previously unseen path, it runs the whole suite. It therefore always contains the narrow selection. For a fixed deterministic outcome at a revision, a failed case covered by the narrower policy stays covered under the broader one. Lean theorem `fallback_subset` proves the corresponding per-test Boolean implication. This property does not depend on the timing experiment or the SQL query implementation.

One later edit affects the shared helper. The label test would fail because the new decoration adds an exclamation mark. The narrow policy has no historical association for that path and runs only smoke. The fallback sees a new path and runs the label test. The full replay checks this prediction. The artifact keeps the commit, path, selected list and failing tests, so the miss can be traced to the rule rather than inferred from the aggregate rate. Another later edit corrupts numeric output on a known path and is detected by both policies.

# Measure the cost of what was omitted

For each replay revision, execute the full, narrow and fallback suites in three rotated orders. The driver records the increase in child-process user and system CPU time for each run. This excludes Git extraction and SQL query planning. It includes Python process startup and import work, which matter for small independent runners. The report takes the median across three observations for each policy and revision and sums those medians across the six revisions. Raw samples remain available to show scheduling and timing variation.

Subtract a policy's summed CPU time from the full suite's sum. This is an empirical difference with the same accounting boundary on both sides. When the saving is positive, divide the number of missed failures by saved CPU minutes. One minute contains sixty billion nanoseconds. If the difference is zero or negative, the rate is undefined. Reporting a rate with a zero or negative denominator would hide a cost problem. For a hand example, a saving of sixty billion nanoseconds and one miss yields one miss per saved CPU minute. The laboratory's real costs are reported separately.

A lower miss rate on six synthetic replays cannot establish a production policy. Reused path patterns favor learning and the unseen helper case is deliberately included. The three cost samples per revision do not give an interval for deployment machines. Scheduling interference, changes in process startup and costly SQL planning could alter the real benefit. To evaluate production value, include those costs and use a longer temporally held-out corpus.

# Link the mathematical and executable evidence

The selector query restricts training observations to edit numbers at or before the cutoff. In `lean/Selection.lean`, `later_excluded` proves that an index greater than the cutoff makes the history predicate false. That proof is a mathematical fact about the stated predicate. The replay additionally checks that its stored training relation contains no later rows. This query-level test addresses the actual database and its imports.

The Lean function missed combines a true failure with an unselected case. `unknown_path` checks a positive and negative selection with the same failure. `no_failure` explains why selecting a subset on an entirely passing commit introduces no observed misses. The theorem `savings_positive` proves positivity of the exact difference under a strict inequality. It says nothing about the direction of a measured timing result. The raw CPU samples and SQL score provide that empirical check.

With n training observations, scanning an unindexed history can cost work linear in n before SQL deduplication. Evaluation cost is the sum of selected test processes. A production selector may use an index on path and historical status or cache its lookup table. Before optimizing query cost, measure it and verify that the same preceding edits are consulted. A query which reads less data by incorrectly crossing a temporal boundary is not a useful speedup.

# Exercises and worked solutions

**Trace the chronological boundary.** Why does replay step seven have no training row? The cutoff is four and seven is greater. The Lean exclusion theorem supplies the exact implication. The database assertion and Git logs show the actual train and replay split.

**Diagnose the unseen helper.** Predict which policy misses the failure when the helper adds punctuation. Narrow runs smoke and omits the label case. Fallback runs all three and detects the same label failure the full suite reports. The executable checks this exact step and `unknown_path` verifies the abstract miss.

**Interpret a rate.** If a policy misses one failure and saves one CPU minute, report one miss per saved minute. If there is no measured saving, leave the ratio undefined. The SQL query handles both paths and uses the actual process observations. `rate_witness` computes the hand example's one-minute saving and `savings_positive` states the required inequality.

# Challenge the rule on a better corpus

Could a selector that adds declared dependency edges miss fewer regressions at the same measured CPU budget? Freeze a history period containing genuine cross-module changes and compare both policies on later revisions. Retain full-suite controls for every held-out revision and report policy calculation time too. If the extra edges consume all the saving or fail to cover the changed dependencies, the improvement claim fails. The current fixture supplies a minimized novel-path witness before studying more complicated cases.

Run `bash code/check.sh` to create and replay the history, verify the database and reproduce the summary. The [predictive test selection report from Meta](https://engineering.fb.com/2018/11/21/developer-tools/predictive-test-selection/) describes a larger production motivation. Our transparent path heuristic is a small experiment with inspectable assumptions and actual execution timings.
