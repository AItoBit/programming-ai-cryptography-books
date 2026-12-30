import VersoManual

open Verso.Genre Manual

#doc (Manual) "Do Agent Rankings Survive a New Test Suite?" =>
%%%
authors := ["AItoBit"]
%%%

30P · Reproduce a coding-agent benchmark, change the hidden tests while holding the patches fixed, and examine the uncertainty of the resulting rankings. The laboratory uses small scripted repair agents so that every candidate, budget decision and disputed result can be inspected.

# Decide what the ranking measures

A leaderboard often treats “passes the tests” as a property of the submitted patch. It is also a property of the test suite. A correct patch should survive a change of tests that follows the same contract. Two imperfect patches can trade places if one suite checks only the cases that the first patch handles and the other suite favors a different region. This book distinguishes the ranking of fixed repair policies from the correctness of their individual changes.

You need elementary Python, Git patches, and proportions. R supplies the paired analysis. Lean checks integer invariants and worked examples. The complete experiment runs locally on a CPU. It uses neither external agents nor private data. The questions are whether a change of suite reverses the highest-ranked scripted policy and whether cases with disagreeing verdicts miss a stated rule.

Start with the contract and work Lab 1 by hand. Then run the experiment before interpreting the table in Lab 2. The uncertainty chapter assumes you can locate both hidden verdicts for a single submission in the raw score table. The final chapter connects that row back to the original program using the stored patch and the blind decision.

There are three units to keep apart. A task consists of a base program and an input-output contract. A submission is the selected patch from one policy for one task. A suite verdict is a Boolean obtained by running that submission against a finite set of examples. A suite can give the same answer as a correctness oracle on every test it contains and still accept an incorrect submission. We will see that discrepancy arise while holding every submission fixed between the two scoring passes.

# Fix the task contract before writing the tests

Each repair takes an integer input x, multiplies it by a positive scale s, then clips the product between inclusive bounds L and H with L no greater than H. Write the required output as the smaller of H and the larger of L and sx. The baseline returns sx alone. In the generated tasks both bounds are multiples of s, so the first input at each cutoff is an integer. The challenge in this lab is judging submitted repairs, and this simple contract makes independent oracle derivations possible.

The 24 tasks vary scale and limits deterministically. All share the same contract family, which sets the scope of the experiment. There are no training tasks or learned parameters. Suite A is written as explicit expected values around the lower cutoff. It also checks a point inside the upper bound. Suite B is constructed in a separate module using its own probe selection and the median of the three integers L, sx and H. It samples the upper cutoff, including values beyond it. Neither suite imports the other or the candidate implementation. This is independence of implementation and test design within one experiment. Independent human authorship is outside the evidence.

A lower-only patch returns the larger of L and sx. For sx at most H and L at most H, its result is also at most H. Applying the upper clip then leaves it unchanged. For sx greater than H, the lower-only patch returns at least sx and the correct result is at most H. These statements are proved in Lean as `lower_only_agrees` and `upper_witness`. `clipped_within` proves both bounds on the correct result for arbitrary integer inputs.

Within the clamp, both operations leave the product unchanged. Below the lower bound, the maximum returns L, and the minimum leaves L alone because L is at most H. Above the upper bound, the first operation retains the product, and the second returns H. These three cases cover every integer input. The bound proof is shorter. Both arguments of the final minimum are at least L, and one of those arguments is H. The result therefore lies between the bounds. When L equals H the clamp is constant. Lean checks these boundary arguments in `clipped_interior` and `clipped_equal_bounds`.

Work one task on paper with L equal to -4, H equal to 6 and s equal to 2. The input -3 must give -4, the input -2 must give -4, and the input -1 must give -2. An implementation that omits the lower clip is exposed by the first observation. An implementation that omits the upper clip can pass these observations and still return 8 at input 4. Suite B makes the other end of the interval visible. Its use of the median follows from placing the product in one of three positions among L, H and that product. The middle element is L when the product is below L, H when it is above H, and the product otherwise.

The task generator supplies positive scales and ordered bounds with a gap. This stronger restriction makes the visible interior inputs informative for this fixture. Invalid scales and inverted bounds are outside the contract. Lean proves the range and interior identities for all ordered integer bounds, including equal bounds. The runtime tests exercise the narrower generated workload.

## Lab 1 · Find what a passing patch missed

Take s equal to 2, L equal to -4, and H equal to 6. A patch clips only the lower side. Show that an input of -3 agrees with the contract, then find the first integer above the upper cutoff that violates it.

Solution. At x equal to -3, the product is -6 and both versions return -4. The cutoff input is 3, so x equal to 4 is the first integer beyond it. The product is 8. The incomplete patch returns 8 and the contract returns 6. `exercise1_lower_case` computes both observations. The Python regression confirms that the lower suite accepts the incomplete patch and the upper suite rejects it. The third evaluator emits the same witness independently.

# Hold the submitted changes fixed

We compare three scripted repair agents called lower-first, upper-first and balanced. A policy maps the task's visible constants to a preferred repair. Some settings trigger a complete clamp and others trigger partial repair patterns. The policies are deliberately small and deterministic. They calibrate the experimental procedure. Their scores cannot rank real coding assistants.

Each task starts from a one-file Git commit. Each policy emits exactly three candidate programs. The first is a zero-return control, the second is its preferred repair and the third is the full clamp. Only two visible interior examples participate in selection. They reject the first candidate and accept the preferred repair, including the incomplete variants. All three attempts are made under the same cap. The selected patch is the first candidate that passes the visible checks. It is stored with the base commit and a content-derived opaque ID, then evaluated by both hidden suites. No hidden result appears in the selection input.

Git records the exact scoped diff. If it is nonempty, `git apply --check` checks applicability on the original file and `git apply` replays it. An empty patch remains a possible candidate and is evaluated on the original source. This avoids silently counting no-op patches as missing. The harness executes only its generated one-function programs. It is not a sandbox for arbitrary untrusted patch submissions.

The comparison protocol fixes what a policy can observe when it chooses a patch. The baseline commit represents the original source. The visible inputs drive selection, and both hidden suites run after selection. A comparison that let a policy generate a fresh candidate after seeing the first hidden result would also measure adaptation to feedback.

The evidence has two complementary identities. The task identifier distinguishes workloads with different constants. The opaque patch identity is attached to one task, so identical edits submitted against different tasks stay distinct in adjudication. On the same task, two policies that select the same repair may share one blind decision. The score table still keeps both rows because rankings are over policies. A separate reveal mapping preserves that join for the subsequent audit.

The finite admission model scans the prefix allowed by the cap and returns the index of the first successful outcome. Each step consumes one entry of a finite list. If the search returns an index, it lies in the permitted prefix and all earlier entries of that prefix failed. For the recorded cap of three, the control fails and the preferred version passes. The third attempt is recorded even though selection has already been determined. Lean formalizes the admission rule over Boolean outcomes. The harness separately checks patch application and program behavior.

## Lab 2 · Predict the ranks from the pass counts

Compute each rank from the table. A rank of 1 is best. Explain why a policy whose pass count stays unchanged can still move.

```
Policy          Passes A / 24     Passes B / 24
balanced              12               12
lower_first           24                8
upper_first           17               24
```

Solution. A ranks lower-first, upper-first, balanced. B ranks upper-first, balanced, lower-first. Balanced gains one position while still passing 12 tasks because lower-first drops below it. Counts use a fixed denominator and pass requires every example in the relevant suite. `exercise2_ranks` checks the ranks using twice-rank arithmetic, which can represent a fractional rank without rounding. For a tied score, the R implementation assigns the mean of the occupied positions. The Lean function computes twice that value as twice the count of strictly higher scores plus the size of the tied group plus one.

# Quantify the uncertainty of the suite change

A defensible resampling unit is the task. Within one bootstrap draw, resample task IDs with replacement and retain all agent outcomes under both suites for each sampled ID. Then recompute the rankings and the rank difference B minus A. Resampling scores independently by suite would destroy pairing. Resampling agents would change the comparison population. Each draw produces one of a small number of rank differences. The interval uses R's type-7 quantile, so an endpoint can interpolate between two realized differences.

The R program uses 1,999 draws with seed 301. Its synthetic-workload percentile interval for lower-first's rank change is 1 to 2, with observed change 2. Upper-first changes by -1, with interval -2 to -1. Balanced changes by -1, with interval -1 to 0. These intervals reflect resampling the fixed task corpus as if its variants were exchangeable. The task generator is deterministic and all tasks share a single algorithm family. The intervals do not estimate uncertainty across human-written repairs, changes in agent training, or new problem domains.

Consider a two-task corpus. Policy P passes both tasks under A but only task one under B. Policy Q passes only task two under A and both tasks under B. Sampling task two twice makes Q tie for first under A and lead under B. Sampling task one twice makes P lead under A and tie for first under B. The same task multiplicity governs both policies and both suites on each draw. Independent draws for the suites would add changes in task composition to the difference we are trying to isolate.

The R program forms a task-by-policy matrix for each suite. It rejects a repeated task-policy row and an incomplete grid. It orders task labels before constructing the matrix, so permuting input rows leaves the result unchanged for a fixed seed. A tie of positions two and three yields rank two and a half. The twice-rank is five: two times one strictly better score, plus two tied scores, plus one. The executable R and Lean solutions both check this example. In a corpus assembled from several repositories, tasks from one repository could share failure modes. Resampling repositories and retaining all their tasks would then address a different and potentially more relevant source of variability.

## Lab 3 · Swap the suite labels

Recompute the same bootstrap after swapping A and B, without changing the seed or row identities. Predict what happens to the point estimates and interval endpoints.

Solution. The rank difference changes sign on every draw. A lower endpoint L and upper endpoint U therefore become negative U and negative L. The R test checks this relation using identical resampled task IDs. Lean's `rank_swap` proves the exact subtraction identity. `exercise3_negation` computes the observed lower-first difference in twice-rank units. Its value of four means a drop of two ordinary rank positions.

# Resolve disputes without exposing policy labels

A disagreement is a task and patch for which exactly one suite passes. The third evaluator receives the task specification and callable patch using only an opaque identity. It does not receive agent labels or either suite's verdict. It searches a contiguous finite integer interval that extends past both cutoffs. Its oracle adds L to the count of integer steps above L that are no greater than the scaled value and at most H. A concrete counterexample states input, expected output and observed output.

There were 23 disputed policy outcomes and 23 distinct blinded patch-task identities in this run. Every disputed patch produced a counterexample. This observed result has a clear mechanism. Each hidden suite can miss a side of the range, while the adjudication explores both. A counterexample refutes a total-correctness claim. The absence of a counterexample on this finite search would not establish universal correctness. The adjudicator is automated and has no human independence claim. The blind table is retained separately from the mapping that reveals agent and suite outcomes.

The adjudication oracle implements clipping as a counting rule. Enumerate each integer from L plus one through H. If the product is below L, none of these integers are at most the product, so adding the count to L returns L. For an interior integer product there are exactly product minus L counted steps. At or above H every step is counted and the answer is H. When the interval has zero width the enumeration is empty. Lean checks the closed-form bounds and concrete exercise results. The proof of the counting argument is in prose, with the correspondence to the executable adjudicator checked through its witnessed cases.

The search returns the first failing input in its finite ordered scan. It can expose either one-sided omission. Any product past H exceeds the largest result allowed by the contract for a lower-only patch. Any product below L is too small for an upper-only patch. The fixture therefore has a positive control for each direction. A patch that passes both initial suites never reaches the third evaluator, so the witnessed fraction among disagreements cannot estimate the overall false-pass rate of either suite.

## Lab 4 · Audit attempt accounting and blind replay

Inspect a row with accepted attempt 2 and cap 3. Explain how changing the budget to one would affect that row. Then locate a disagreement in the blind decision table and identify a witness without consulting the agent mapping.

Solution. With one attempt only the control runs, and it fails the visible tests. At cap three the first visible pass is the second attempt, at zero-based index one. `exercise4_cap` verifies both cases in the abstract admission model. The Python test checks that all recorded tasks retain a cap of three, that the blind identities are the disputed ones, and that every reported blind verdict is backed by failure. The evidence files keep the adjudicator input and the reveal table separately.

# Reproduce and extend the benchmark

Run the Python harness to reconstruct the Git bases and patches from the declared task generator. Run R to compute scores and intervals, and run Lean for the arithmetic claims.

```
python -B code/benchmark.py data
python -B -m unittest discover -s code -v
Rscript code/analyze.R data/scores.csv data/summary.csv
Rscript code/test_analysis.R
(cd lean && lake build)
```

Find a row where the suite flags differ. Copy its opaque key and locate the same key in the blind decisions. Read the witness input and the expected and actual values. After recording the disagreement, look up the policy in the reveal table and inspect the edit in the patch archive. Match the missing operation to the side reached by the witness. The Python tests exercise Labs 1 and 4, the R tests check Labs 2 and 3, and the Lean project checks the arithmetic example in each lab. Git supplies the patch representation and execution record for Lab 4.

For T tasks, P policies and C candidates per submission, the harness generates T times P times C candidates. Scoring selected patches needs O(T P K) evaluations for at most K examples per suite. These counts treat a call to the integer model as one operation. The bounded adjudicator takes O(I W) arithmetic steps in the worst case for I candidate inputs and W counted steps across the range. It can stop early on the first disagreement. A closed-form oracle would reduce the per-input arithmetic, at the cost of giving up the experiment's third derivation of the contract.

R resamples T indices per draw, computes column means for the P policies and ranks both sets of means. With comparison sorting this takes O(T P + P log P) work per draw. The two score matrices take O(T P) cells and the stored bootstrap differences take O(B P) for B draws. Git process startup, allocation and interpreter overhead add work outside these models.

A falsifiable follow-up asks whether the ranking remains reversed when each suite includes both sides with the same balance. Keep the candidate patches and attempt budgets fixed and generate two new suites from preregistered independent sampling processes. If rankings converge and disputed failures drop, the directional coverage explanation gains support. If the inversion persists, inspect which additional contract dimensions were overrepresented. Such a follow-up should reserve held-out task families before comparing real agents.

For a first test, reuse the 24 tasks and set a decision rule before rerunning. Give each suite two probes beyond each boundary, hold the candidate files fixed, and use the same task resamples. Every incomplete one-sided edit should now be caught by both suites. Any remaining disagreement on this workload would lead first to a check of the expected-value computation and patch replay. Agreement here would support the mechanism for clipping. The next test would change the contract family, retaining separate suite authors and holding a set of tasks out until the comparison protocol is fixed.

The [SWE-bench paper](https://arxiv.org/abs/2310.06770) motivates an evaluation unit consisting of a task, repository state and code change. This lab uses controlled one-file fixtures in place of its repository tasks. The [Git apply manual](https://git-scm.com/docs/git-apply) describes patch checking and application. The proof map links every claim to its hypotheses. Git replay, Python tests, R outcomes and formal theorems each provide different evidence.

Primary sources were checked for this edition on 30 December 2026. The reproduction receipt records the versions used for this run.
