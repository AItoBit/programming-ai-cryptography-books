import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can Optimizers Learn From Negative Results?" =>
%%%
authors := ["AItoBit"]
%%%

# Keep the attempts you would otherwise delete

Suppose a tensor compiler has six implementation choices and time to try only three. On a previous operator, the best schedule widened a loop eight elements at a time. Should you try that implementation first on a new operator? A list of winners may support the choice, but it does not distinguish a schedule that almost won every previous comparison from one that lost badly or produced incorrect output. A useful search history keeps those different outcomes distinct.

We will compile actual operators with Apache TVM, verify every candidate against NumPy, and replay three orderings under the same budget. The search loop is small enough to enumerate its full reference space. That makes an important distinction visible. Reordering a complete list cannot remove its best member. Trying only the first few members still can miss the best. Those propositions sound similar until a transfer decision depends on them.

The reader should know Python, array operations and the use of a median to summarize repeated measurements. The Lean section introduces a list theorem without assuming knowledge of TVM internals. Start with the operators, then trace the order rules by hand before running the compiled experiment. The final chapter gives a falsifiable extension for a larger schedule space.

# Build a finite compiler experiment

An operator reads two FP32 vectors and writes a third. Training uses addition and multiplication at three sizes. Holdout uses two different operators, an affine combination and an absolute difference, at four sizes with several irregular tails. The input values are small integers exactly represented in FP32. Each reference operation is executed independently by NumPy and compared to the whole output, not a checksum. The manifest [workloads.csv](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20F-can-optimizers-learn-from-negative-results/data/workloads.csv) fixes the operator split and size in advance.

The schedule space is scalar, vector widths two, four, eight and sixteen, and a deliberately incorrect proposal. Each vectorized implementation partitions the vector into full packs and an explicit scalar tail. The integer quotient gives the number of full packs. For length 17 at vector width eight, packs cover indices zero through seven and eight through fifteen, and the tail writes index sixteen. Deleting the tail may leave an output cell uninitialized, so the harness starts the buffer with nonfinite sentinels and verifies every element before accepting any timing.

The incorrect proposal writes the first input rather than the specified function. It is deliberately included as a correctness control, not represented as a bug in Apache TVM. For example, addition at a position with inputs two and three should yield five. The mutant writes two and is refused by the equality check. Each task has a fixture that detects this mutation. A failed candidate is retained with its source and compilation duration but has no evaluation time and no numerical rank.

The [experiment driver](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20F-can-optimizers-learn-from-negative-results/code/search.py) generates complete TIR for every proposal, compiles to the LLVM CPU backend and keeps those generated files. The program expresses loop grouping directly instead of running a general-purpose AutoTVM or MetaSchedule invocation. It is an experiment about how to order a finite space. TVM still performs real lowering and code generation, and each proposal executes actual compiled code before its outcome is recorded. A different compiler could merge choices into identical machine code. That possibility is part of the interpretation, rather than evidence of speed differences.

# Decide what failure means

Record one of two outcome categories first. A valid implementation compiled and matched the reference. An incorrect one did not match the reference, in which case its runtime is ineligible. Then attach measurements only to valid outcomes. On training tasks, a valid schedule more than 20 percent slower than that task's fastest tuning median counts as a relative loss. That threshold defines a policy feature. It is not a statistical decision or a proposition that a schedule remains slow on different operators.

Separate correctness, compilation and measurement costs. We time the compilation path independently of the executable invocation. Once an executable passes validation, the tuning phase uses five groups of thirty invocations. Confirmation uses nine groups of fifty. A group time includes Python dispatch into the compiled executable and the work performed by that executable, divided by the group size. It excludes input preparation, construction of the executable, the post-group NumPy comparison and serialization. Every measured group is followed by an exact content check.

Keep the samples instead of just the minima. A short kernel can be dominated by call overhead and the timer. CPU caches are warm because the same inputs are used in successive invocations, and frequency or external load may vary with the position in the sequence. A group is an elapsed measurement over repeated calls, not thirty independent process runs. This setup gives reproducible arithmetic and descriptive measurements. It does not by itself estimate variability across machines.

# Compare three search policies

The fixed policy uses the declared schedule order. The winners policy sorts by the number of training wins, preserving declared order for ties. The failure-aware policy prioritizes the lowest number of training losses, then the largest win count, then the same declared order. Both transferred policies consult only the three training tasks. In particular, neither gets to select a different schedule after observing the confirmation benchmark of a held-out task.

For a hand calculation imagine two training tasks, and three schedules A, B and C. Suppose A wins the first and loses by more than the threshold on the second. B wins the second and is only slightly behind the first winner on the first task. C does not win and is a relative loss on both. The winners order ties A and B, and declared order can put A first. The failure-aware order puts B first because it has no losses. If operator family shifts toward a case where A is uniquely fast, the same failure-aware ranking can be worse under a small budget. That possibility makes the comparison worth testing.

Every ordered view contains the complete six-candidate space. The first-near rank asks how many attempts are needed before the ordering encounters a schedule within five percent of the full confirmation reference. This metric uses the confirmation measurements retrospectively. It is not a stopping rule that an actual search can apply without knowing the reference. For the fixed budget of three attempts, select among the attempted valid candidates using tuning measurements. Then report the selected schedule's median confirmation time divided by the fastest median confirmation time among every valid candidate. A ratio near one is good. If no valid candidate was attempted, record a missing selection. A missing selection must not be interpreted as fast.

Searching the full reference space is affordable here. The work grows with the number of tasks, schedule candidates and timing repetitions, plus compilation time per candidate. Replay of a ranked list takes linear time in the number of attempts once the list has been ordered. The tie-breaking order and the rank policy are fixed before evaluation. Python sorting costs order of the candidate count times its logarithm and is outside the recorded tuning times.

# Give a guarantee about membership, then limit it

The [Lean library](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20F-can-optimizers-learn-from-negative-results/lean/Replay.lean) models one stable preference stage by concatenating the list satisfying a Boolean preference and the list that fails it. For any candidate, either the preference bit is true and the first filter retains it, or it is false and the second filter retains it. The statement `full_membership` gives both directions of that claim. The theorem `full_winner` then preserves a minimizing element, assuming it was present in the input and was no more expensive than any element of that input. No performance proposition about the compiler is required for those results.

A stable sort by loss and win features is a more general ranking implementation than the single stage in Lean. Its executable invariant is checked directly by matching the set and length of every ranked list with the original declared space. The library proves why a stable preference by itself cannot hard-prune any candidate. It does not prove that the Python sort is correct or that its measured priorities generalize. The two pieces of evidence have different subjects.

Take an input list whose declared first two schedules are zero and one. If schedule zero previously lost, a blacklist might remove it. On a new task its cost could be five while one costs eight. The fastest known choice is then missing from the filtered list. The Lean declaration `blacklist_sample` checks this counterexample's set membership and strict cost ordering. The executable lab contains the same controlled comparison. It is synthetic, and it is kept apart from the compiled timings. The `budget_sample` theorem shows a second boundary. Even if a rank policy retains a schedule in its complete list, truncating to an insufficient prefix can omit it. The `tie_sample` statement checks that a stable single stage does not reorder equally preferred candidates.

# Run the measurement and inspect every result

Run `bash code/check.sh` from the volume directory on Linux. It creates a temporary Python environment with Apache TVM 0.27.0.post1 and NumPy 2.3.5. It requires the LLVM CPU backend in the distributed package. The script saves exact tool versions, the CPU description, every generated TIR program, every outcome, every timing group and the holdout replay. Find the observed data in [outcomes.csv](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20F-can-optimizers-learn-from-negative-results/evidence/outcomes.csv), [the sample trace](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20F-can-optimizers-learn-from-negative-results/evidence/samples.csv) and [the replay](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20F-can-optimizers-learn-from-negative-results/evidence/replay.csv). Rebuild Lean separately with `cd lean` followed by `lake build`.

There are seven operator-size tasks and six candidate programs per task, making 42 independent compilation attempts. The deliberate mutant fails numerical validation on each task. This confirms that timing is gated on correctness in the observed experiment. The remainder include every valid schedule, even slow ones. Below, low first-near ranks indicate less search under the stated retrospective criterion, and low confirmation ratios indicate less retained regret after three attempts.

The fixed policy had median first-near rank 1 of six candidates and a median confirmation ratio of 1.010 after the three-placement budget, across four held-out tasks.

The winners policy had median first-near rank 1 of six candidates and a median confirmation ratio of 1.001 after the three-placement budget, across four held-out tasks.

The failures policy had median first-near rank 1 of six candidates and a median confirmation ratio of 1.001 after the three-placement budget, across four held-out tasks.

The confirmation ratio uses the minimum of measured confirmation medians in a very small space. Noise can favor a lucky winning candidate. Compare the paired per-task rows before interpreting a median across four tasks. A policy can help one operator and hurt another. If policies produce equal orderings, the data give no observed information advantage for the added features in this study. If they differ, a difference on this fixed corpus still does not imply a robust effect across operator families. Report these negative results as part of the evidence rather than changing features until the aggregate looks favorable.

# Exercises and solutions

**Trace a tail.** With length 17 and vector width eight, write the half-open intervals of the full packs and the tail. The solution is zero to eight, eight to sixteen and sixteen to seventeen. The generator emits these from integer division and remainder. Re-run it against a NumPy oracle using the irregular tasks in the manifest to check the same boundary pattern. Omit the final write in a copy of the source and the initial sentinel remains in the last lane. The shipped mutant demonstrates an additional wrong-result case without altering the archived correct source.

**Predict an order by hand.** Use the A, B and C example in the policy chapter. Under a budget of one, winners can choose A before B, while the failure-aware rule chooses B. With a full budget the eligible candidates are unchanged, which is the property proved in `full_winner`. The executable replay checks that property for all three lists. Look at the fixed and learned order columns before interpreting the best costs. Their observed first-near ranks depend on the held-out timing, not on the training counts by themselves.

**Give a case where pruning is wrong.** Remove scalar because it failed in one previous context. Let the unseen scalar cost be five and the vector alternative cost eight. The removed implementation is now optimal. The controlled Python example checks this and `blacklist_sample` establishes the finite counterexample. As a further negative test, truncate a reordered complete list. The minimal prefix can miss a candidate even though the full list would retain it, as shown in `budget_sample`.

# Test whether history transfers at larger scale

A falsifiable follow-up is that a loss feature improves the median paired rank on previously unseen operators after tuning cost, rather than merely improving a small warm-cache benchmark. Freeze a larger operator, datatype and target split at the family level, with no duplicated generated shapes crossing the boundary. Keep predeclared budget, cost accounting and correctness thresholds. Use a baseline that treats slowly executing and incorrect schedules differently, and keep the blacklist variant as a documented control. A policy that saves attempts by excluding known high-quality configurations on the held-out set would fail the intended condition.

Two plausible explanations predict different outcomes. If negative observations encode a stable constraint such as an invalid layout, failures should carry across related operators with the same layout contract. If they mostly encode a microarchitecture-dependent slowdown, a new target or larger input may reverse the relationship. Separate the statuses and compare transfer within and across hardware. A paired design can measure whether a supposedly transferable loss is still informative once winner count, target and input size are held constant.

# References

Tianqi Chen and collaborators, [Learning to Optimize Tensor Programs](https://arxiv.org/abs/1805.08166), NeurIPS 2018, motivates learning from measured schedule outcomes. The [Apache TVM MetaSchedule tutorial](https://tvm.apache.org/docs/deep_dive/tensor_ir/tutorials/meta_schedule.html) describes a broader search framework. The [TVM 0.27 package](https://pypi.org/project/apache-tvm/0.27.0.post1/) supplies actual compilation and execution for the fixed space in this edition. The [Lean reference](https://lean-lang.org/doc/reference/4.19.0/) describes the proof environment. Sources consulted 2 January 2027.
