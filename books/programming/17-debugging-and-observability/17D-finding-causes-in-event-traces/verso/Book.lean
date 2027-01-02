import VersoManual
open Verso.Genre Manual

#doc (Manual) "Finding Causes in Event Traces" =>
%%%
authors := ["AItoBit"]
%%%

# Treat chronology as a constraint

An incident report says that a warning was logged just before a failure. A graph of the timestamps makes the warning stand out. A repair disables the warning, but the failure still occurs. The unsuccessful repair does not make the chronology wrong. It reveals that two signals had a shared origin. This book builds a simulator in which we know the generating equations, then compares the earliest diagnostic question we can answer from ordering with the effect of an intervention.

You need Boolean expressions, Python data structures and basic tabulation in R. An event trace is a sequence of observed names with timestamps. An intervention here replaces one equation by a specified value and leaves the other equations unchanged. This definition creates a paired comparison because we reuse the same upstream state. An arbitrary production change might affect several equations, so the interpretation of a simulated intervention must be kept within this model.

# Build two paths from a shared input

Let S be a shared disruption, L an independent local backlog cause and N an independent warning trigger. The warning is present when S or N holds. Backlog is present when S or L holds. A failure occurs exactly when backlog is present. The warning is outside the failure equation. S is an upstream cause of both warning and backlog. Holding L false makes S a sufficient cause of the failure. When L is true, clearing S alone can leave the failure unchanged.

For one episode with S true and L and N false, the simulator produces a backlog signal in the 300 tick band, a warning in the 400 band and a failure in the 500 band. Each event has between zero and twenty additional ticks of jitter. Even the latest possible backlog event precedes the earliest possible warning. The warning is nearer to the failure although the backlog is on the causal path. The formal declaration `warning_in_last_band` verifies the stated timestamp ordering. Ordering rules can exclude events after an effect under a reliable clock. They cannot by themselves decide which of two earlier events changes the effect.

# Pair outcomes by the upstream state

The first intervention forces the warning to be absent. It breaks the equation that generates the warning and leaves the backlog calculation unchanged. If S caused backlog, the failure remains. The second intervention forces backlog to be absent and necessarily prevents the failure. An upstream intervention sets S false and regenerates downstream values. It may change both signals. A local intervention sets L false and may leave S present. Explicitly state which equation changes when describing a diagnostic experiment.

The code enumerates every Boolean choice of S, L and N. It repeats each configuration twenty times with seeded timestamp jitter. This gives 160 episodes and 120 observed failures. Each observation is paired with the same Boolean state under the warning, backlog, shared-input and local-input interventions. R reconstructs the failure cohort from the event table and compares the latest-event rule with the paired intervention result. Among recorded events, the direct modifiable cause is the event whose suppression prevents the failure. This defined question is different from finding every upstream cause.

The latest-event rule chooses the warning in 100 failures and the backlog in 20. The intervention rule chooses backlog in all 120 failures. No failure is eliminated by removing the warning. Removing S alone prevents forty failures, and removing L alone prevents forty. Clearing both prevents all 120. These results follow from enumerated configurations. The observed differences are reproduced in the CSVs. Replicating timestamps does not create new structural cases. It demonstrates insensitivity to the stated jitter bands and supplies no confidence interval over real incident systems.

# Exhibit two structures with the same trace

For episodes without independent local backlog or warning noise, consider an alternative model. Let S produce the warning and let the warning produce backlog. When observing normal runs with S false or true, this chain gives the same states as the shared-parent model. We can assign the same logged event ordering in both models if event timestamps record detection rather than the exact instant a variable changed. In particular a backlog event could be written before a delayed warning log even if warning state changed first.

Now hold S true and set warning false. In the shared-parent model, backlog is still true and failure remains. In the chain, backlog follows the forced warning and failure disappears. Thus the two structures agree on the selected observational cases and differ under intervention. This is a constructive demonstration of ambiguity on the defined dataset, rather than a general claim that time-series observations can never identify cause. Restricted parametric assumptions, measurement semantics or additional upstream observations could supply new constraints.

# Prove what the simulator assumes

In `lean/Causality.lean`, `warning_irrelevant` reduces both outcome expressions to the same backlog equation. `busy_prevents` reduces the failure to the forced value false. `shared_removal_leaves_local` removes one disjunct from the backlog rule and leaves the other. `both_inputs_removed` reduces that rule to false. These proofs specify exactly which equation is surgically replaced or which exogenous value changes. The simulator holds the other upstream values fixed.

For `observational_agreement`, split on the Boolean shared cause. When it is false, all three states are false under either structure. When it is true, all three states are true. The assumption of absent local and warning noise is explicit in the statement. The proof of `intervention_disagreement` evaluates both resulting triples after setting the warning false. These are proofs of the structural equations. The independent R summaries and event table checks establish what the local executable produced.

Each episode evaluates a constant number of Boolean equations and produces at most three events. The simulator and analysis use linear work in the number of episodes for this small fixed graph. A general diagnosis may need to evaluate many candidate interventions, or may be impossible to perform safely or cleanly. A useful next tool would report uncertainty when two viable interventions have indistinguishable observable effects.

# Exercises

**Misleading proximity.** Use a shared-only episode. Which candidate is chosen by sorting events by time, and what happens if you remove it?

**Missing single repair.** With both S and L true, calculate the outcomes of removing S and then of removing both S and L. Explain why the first repair fails.

**Indistinguishable reports.** Construct normal and intervened observations for the shared-parent and chain models with S true and independent causes absent. Decide which observations distinguish their structures.

# Worked solutions

**Misleading proximity.** The warning comes last among the candidate precursors. Its removal changes the warning but preserves backlog and failure. The Python fixture checks the ordered events and paired outcomes. The Lean timestamp and warning lemmas establish the two constituent facts, and the R table exposes how frequently the rule picked the warning on the finite corpus.

**Missing single repair.** Removing S leaves true local backlog, so the failure stays. Clearing both upstream inputs removes backlog so failure is false. `dual_source_witness` proves the three case outcomes and the executable checks the paired episode data before the R analysis counts all forty dual-input failing episodes.

**Indistinguishable reports.** In a normal run, both structures have warning, backlog and failure true. When warning is forced false, the shared-parent model keeps the last two values true and the chain sets both to false. The Python exercise and `intervention_disagreement` verify those triples. Matching chronological observations here cannot predict the effect of the warning intervention.

# Test the dependence on observed variables

Would observing the upstream signal before backlog improve diagnosis at the same trace budget? Compare the latest-event rule with a model-aware method after hiding snapshots of S in a prespecified fraction of episodes. Include a further common cause of both recorded upstream signals and test on new graph structures. A case in which the added observation preserves a false diagnosis refutes the claim that recording S is sufficient. The present experiment deliberately grants the paired intervention method access to the simulator. Matching budgets of observability and intervention is a separate question.

Run `bash code/check.sh` to rebuild the event and episode files and compare the results in R. [Pearl's causal diagrams paper](https://bayes.cs.ucla.edu/R218-B.pdf) supplies the structural distinction between observing and intervening. This chapter instantiates the distinction in a fully specified small simulator with known outcomes.
