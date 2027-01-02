import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can Releases Adapt to Evidence?" =>
%%%
authors := ["AItoBit"]
%%%

# Two release plans under the same weather

Suppose a release begins with five percent of traffic on the new binary. At the second checkpoint the new users see more errors than the control group. A fixed timetable moves to twenty percent regardless of the observation. An evidence-driven gate can hold, but that decision also costs time when random variation has produced a misleading difference. A sensible comparison accounts for user exposure, decision delay, and the quality of the observations the gate uses.

This book simulates the two policies over a common sixteen-hour horizon. The outcome is a synthetic request failure, the policy observes only bounded samples, and the simulator retains the known excess error probability for evaluating impact. You will trace a sequence by hand, implement the policies in Go and Python, reconcile their full event ledgers, and inspect where the evidence-driven rule is too slow or insufficiently sensitive.

You should know elementary discrete probability, conditions and data structures, and how to execute Go and Python from a shell. The formal model uses Lean 4. The laboratory needs no production deployment, cloud resource, user traffic, or monitoring account. All error counts and expected user impact are generated under the model.

# Time, allocation and observability

At the start of hour zero, both policies expose five percent of the simulated traffic to the candidate. Subsequent stages expose twenty, fifty, and one hundred percent. The schedule policy uses two hours at each of the first three stages, so full exposure begins at hour six. An adaptive action at an hour's end changes the share only for subsequent hours. A rollback has zero exposure starting the next hour. It cannot undo the candidate requests that already happened.

At a checkpoint simulate a diagnostic sample of two hundred candidate requests and two hundred matched control requests. The samples have equal size, so the difference in failure counts is proportional to the difference in rates. A difference of at least five failures marks a red observation. Five out of two hundred means an excess of 2.5 percentage points. A smaller difference is green. Each candidate sample uses the same baseline failure probability as the control plus the simulator's known excess risk. The gate gets the sample outcome and does not see either probability. A separate diagnostic control is available to the model even when customer exposure reaches one hundred percent. In production such a control requires holding back a reference deployment or replaying comparable traffic. Without comparable control observations, this model does not describe the full-exposure phase.

In the adaptive policy the state comprises a stage, the latest consecutive streak of one green or one red, and a stopped flag. At a first red, hold the current share. A consecutive second red triggers rollback. A green following a red resets the streak to one green. Two greens in a row promote one stage and clear the streak. At full exposure, two green checkpoints leave the release in the fourth stage. It can still roll back later. Once stopped, the release stays stopped for the trial. The recording code writes absent cohort observations after stopping. The synthetic workloads contain potential observations for both policies so repeated trials can share inputs. The adaptive policy does not consult those potentials after rollback.

# Work the decisions by hand

At hour zero, suppose the control sample has four failures and the candidate nine. The difference is five, making the first checkpoint red. At hour one, let the two counts be three and eight. The difference is again five. The second checkpoint rolls the candidate back, so hour two has no exposure under this gate. The fixed policy instead has twenty percent exposure in hour two. If the difference at hour one were four, it would reset the streak to one green. A further green at hour two would promote the candidate at hour three. The prior red pauses the timetable even when it does not cause rollback.

Now suppose the first two checkpoints are green. The adaptive policy enters twenty percent at hour two with the streak reset. Two more greens enter fifty percent at hour four, and two more enter one hundred percent at hour six. This path recovers the fixed timetable under clean observations. Without the reset after promotion, a single green in a new stage could cause another promotion, undermining the two-hour evidence requirement. At the highest stage the rule must also avoid incrementing past the configured allocation array.

# Impact is expected excess, not measured errors

The simulator draws between twenty thousand and fifty thousand customer requests for each hour. Suppose one hour has forty thousand requests, an allocation of five percent, and a true excess error probability of 550 basis points. Two thousand customer requests are assigned to the candidate. At 0.055 excess failure probability, the expected excess is 110 errors. The ledger stores an exact integer numerator: requests times allocation expressed as an integer percentage times excess expressed in basis points. Dividing by one million gives the expected count. Keeping integer units to the point of aggregation lets the Go and Python ledgers agree exactly without floating-point rounding issues.

The diagnostic counts answer a different question. They are the evidence visible to the gate, so a high sample difference can occur in a harmless scenario. The expected impact conditions on the simulator's latent probability and the policy's allocation. It measures the expected number of excess requests under the synthetic model, not the probability that distinct real customers are harmed. A common shock can raise both candidate and control errors without raising the true differential. For independent samples their count difference still fluctuates. Correlated interference, retries, effective sample size, and error severity can all change the practical consequences.

# Formal model and boundary contracts

In the [Lean library](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22F-can-releases-adapt-to-evidence/lean/Rollout.lean), `redSignal` models the threshold for an integer difference, and `next` implements the gate transition over a three-valued streak. The theorem `stage_bounded` assumes the incoming stage is at most three and proves that it stays in bounds. The proof inspects the transition. Holding, observing, stopping, or remaining stopped preserves the old stage. Promotion requires a stage less than three and increments it by one. `stop_absorbing` takes a stopped state and proves it cannot move. `second_red_stops` assumes a prior red streak and proves the stopped flag after another red, including the case already stopped.

The proof `impact_monotone` assumes the request count and excess risk are fixed and shows the expected-impact numerator is monotone in the allocated share. Multiplication by a natural number preserves order. `zero_share` gives zero exposure contribution when the release is stopped. These are deterministic results about the transition and arithmetic. They say nothing about how often noise will cross the threshold. The Go and Python implementations enforce valid seed, policy, gate stage, streak, and sample-difference bounds, and their ledger agreement checks source correspondence over the simulated workloads. There is no verified translation between Lean and either executable.

For T checkpoints and n observations per cohort, generating evidence costs order T times n. The transition itself needs constant state and constant time per checkpoint. The ledger stores one row per policy hour. Both generators use the same multiplication-and-remainder sequence over exact integers. The work of sampling is independent of selected exposure, an assumption granted by the large synthetic request volume and diagnostic control. Workloads with tiny canaries would violate that assumption. They need a delayed checkpoint or a detector that incorporates the actual sample sizes.

# Laboratory controls

Run `bash code/check.sh` from the volume directory. The entry point prints the installed versions, runs the Go and Python test suites, checks Go formatting, and uses both programs to generate the full ledger. It compares their CSV bytes and aggregates the observed decisions and synthetic impacts. [Go implementation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22F-can-releases-adapt-to-evidence/code/main.go), [Python implementation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22F-can-releases-adapt-to-evidence/code/rollout.py), [ledger](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22F-can-releases-adapt-to-evidence/data/rollouts.csv), [analysis](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22F-can-releases-adapt-to-evidence/code/analyze.py), [summary data](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22F-can-releases-adapt-to-evidence/data/summary.csv), and [verification log](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22F-can-releases-adapt-to-evidence/evidence/runtime.log) form the reproducible record. Go and Python are both required by the project fiche. The analysis is an additional Python entry point; the full simulation and gate exercises are implemented in both languages.

Five scenarios use sixty seeds each. In steady conditions the baseline rate is one percent. The common shock adds 450 basis points to both cohorts at hours four through seven. Neither of those scenarios has candidate-specific excess risk. The early regression adds 550 basis points to candidate requests from the start. The late regression adds that risk at hour six, when a fixed release first reaches full exposure. The weak regression adds 120 basis points throughout, below the threshold in expectation. These workloads separate a control-wide problem, a strong candidate-specific problem, and a candidate-specific regression that may be hard to distinguish from noise.

Record, for the adaptive policy, the count of runs with at least one hold, the count of rollbacks, the count that reached full exposure, and the median first full-exposure hour conditional on reaching it. Reaching full exposure once does not imply remaining there. A run that never reaches full exposure stays unobserved at the horizon. Do not replace it with a sixteen-hour full-exposure value. Report both marginal means of expected excess events and the empirical 5th and 95th percentiles of the paired difference, adaptive minus fixed. Pairing keeps the two policies on the same latent workload and potential observation stream. The empirical range describes across-run variability of differences. It is not a confidence interval for the mean or evidence about production deployments.

# Results and a testable decision rule

steady: the adaptive policy reached full exposure in 60 of 60 runs. There were 14 runs with a hold and 1 with a rollback. The median first full-exposure hour among those runs was 6. Mean simulated excess events were 0.0 on the fixed schedule and 0.0 under the gate. The central empirical range of paired changes ran from 0.0 to 0.0 events.

common shock: the adaptive policy reached full exposure in 57 of 60 runs. There were 38 runs with a hold and 5 with a rollback. The median first full-exposure hour among those runs was 6. Mean simulated excess events were 0.0 on the fixed schedule and 0.0 under the gate. The central empirical range of paired changes ran from 0.0 to 0.0 events.

early harm: the adaptive policy reached full exposure in 0 of 60 runs. There were 60 runs with a hold and 60 with a rollback. The first full-exposure hour was unobserved in all adaptive runs. Mean simulated excess events were 21880.5 on the fixed schedule and 204.7 under the gate. The central empirical range of paired changes ran from -23765.4 to -19133.6 events.

late harm: the adaptive policy reached full exposure in 57 of 60 runs. There were 60 runs with a hold and 60 with a rollback. The median first full-exposure hour among those runs was 6. Mean simulated excess events were 19005.9 on the fixed schedule and 3873.9 under the gate. The central empirical range of paired changes ran from -17117.7 to -12622.6 events.

weak harm: the adaptive policy reached full exposure in 46 of 60 runs. There were 59 runs with a hold and 22 with a rollback. The median first full-exposure hour among those runs was 8. Mean simulated excess events were 4773.9 on the fixed schedule and 3064.2 under the gate. The central empirical range of paired changes ran from -4913.1 to 0.0 events.

Read the harmless scenarios first. A rollback there cannot reduce the model's candidate-specific excess events because the numerator is already zero. It can delay a valid candidate and could protect against a common external problem only incidentally. Absolute reliability checks complement a relative candidate comparison. The canary design simulates such common problems, but the particular rule deliberately uses only the differential.

The early regression lets the gate intervene before much exposure if the two red observations arrive quickly. The late regression tests whether continuing to measure at one hundred percent matters. The weak regression tests the policy's ability to react to a risky candidate whose expected difference is too small to clear the nominal threshold at most checkpoints. Controls with clean baselines and larger diagnostic samples would improve precision about lower error differences, subject to the limits of the sampling mechanism. Frequent checking can create additional false stops because a rare red run has more chances to occur. The model uses exactly sixteen hourly checkpoints for every seed and both policies.

A falsifiable follow-up is that increasing the diagnostic cohort to eight hundred and lowering the gate threshold to a one-percentage-point estimated difference reduces weak-regression impact while keeping harmless false rollbacks below five percent. Predeclare both success criteria, keep the traffic and potential rates paired across variants, and report the harmless rollback frequency as well as the weak-regression effect. The intervention fails if either criterion fails. Increasing samples and lowering thresholds affect precision and sensitivity together. Vary them independently in a second experiment to isolate their contributions.

# Exercises and solutions

## Try the checkpoints before running the tests

Exercise one. At a five percent rollout, observe candidate-minus-control failure counts of five and five. Mark the state and next-hour share after each checkpoint. Repeat with counts five, four, and four.

Exercise two. Begin at the twenty percent stage with one green checkpoint already recorded. Give one more green, then ask what changes if the same situation starts at one hundred percent. Explain why a promoter that never resets the streak skips required observations.

Exercise three. Calculate the expected excess on forty thousand requests at five percent allocation and 550 basis points of incremental risk. Give the value for a stopped release and describe a case in which the diagnostic counts disagree with the sign of the observed differential under a positive latent risk.

## Solution to the threshold exercise

Five failures is red because the comparison includes equality. In the first trace the gate holds after the first observation and rolls back after the second. The next-hour shares are five and zero. In the second trace it holds at five, observes a green and keeps five, then promotes to twenty. Lean's `threshold_exercise`, `second_red_stops`, and `gate_exercise` establish the relevant transition cases. The [Go tests](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22F-can-releases-adapt-to-evidence/code/main_test.go) and [Python tests](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22F-can-releases-adapt-to-evidence/code/test_rollout.py) assert threshold behavior, post-stop behavior, and a green resetting the red streak.

## Solution to the promotion exercise

At twenty percent, the second green moves to fifty and resets the streak. At one hundred percent, the state keeps its maximum stage and records the latest green. The next red can still start a rollback sequence. The case evaluations in `gate_exercise` and the general `stage_bounded` theorem justify array-safe promotion from all valid input stages. Both executable test suites check the promotion and the maximum-stage boundary.

## Solution to the impact exercise

The numerator is 110,000,000. Dividing by one million gives 110 expected excess failures. Zero share gives exactly zero. If the candidate sample happens to record one failure and control two, a positive latent excess still yields an observed difference of minus one. That sample would be green even though the expectation of the difference is positive. The code keeps realized diagnostic counts and latent impact units in separate ledger fields. The concrete value and zero rule are checked in Lean with `exposure_exercise` and `zero_share` and in both languages' exercise suites.

# Sources

Google, The Site Reliability Workbook (2018), Canarying Releases. The section on imperfect isolation discusses controls, shared infrastructure and absolute service objectives. [Official chapter](https://sre.google/workbook/canarying-releases/).

Go documentation, [Go 1.23 release notes](https://go.dev/doc/go1.23), and Python 3.12 documentation, [Statistics module](https://docs.python.org/3.12/library/statistics.html). The Go project declares its language version and needs no external modules. The executed versions of both toolchains are recorded in the runtime log.
