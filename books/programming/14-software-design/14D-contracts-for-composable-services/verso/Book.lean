import VersoManual
open Verso.Genre Manual

#doc (Manual) "Contracts for Composable Services" =>
%%%
authors := ["AItoBit"]
%%%

# Did the order fail, or did only the response fail?

An order requests a reservation and then a charge. The client sends the charge, the service records it, and the acknowledgement disappears. A timeout alone cannot tell the client whether a retry would repeat an effect. The service contract must describe what the recipient remembers and what obligation an acknowledgement carries. This book models a local workflow for one order and explores all retry histories up to a stated budget. You need finite-state machines, boolean logic and a basic idea of a network timeout.

The workflow starts at reserve, moves to charge only after an acknowledgement, and finishes after the charge has been acknowledged. A stage can also exhaust its retry allowance and abort the workflow. For each active stage, an attempt has three possible outcomes. A dropped request changes only the attempt counter. A lost acknowledgement applies the service effect and advances the counter. An acknowledged attempt applies the effect and advances the workflow, resetting the retry counter for the next stage. Treat the counters and remembered effects as the entire model state.

# Separate safety and progress

Each service remembers the effect of this order. On retry it records the same result instead of applying a second effect. This one-order model represents remembered effects with zero or one. The general implementation contract requires a stable order identity and an atomic check and record at the service that owns the effect. If a payment provider and the identity store commit independently, a crash between them leaves a gap outside this model. In a real service the idempotency key and effect must have a documented lifetime.

The safety invariant says that each effect occurs at most once, a charge cannot precede the reservation and a completed order has both effects. In the initial state all effects are zero. An acknowledgement at reserve sets reserved and advances the program, so the precondition for charge is established before any charge operation. Every later retry leaves an already recorded effect equal to one. On any final abort, already applied effects remain recorded. This transition rule is intentional. The model makes no rollback guarantee on a timeout.

Lean's `replay_idempotent` shows that an abstract stable marker makes the apply-once operation idempotent for any initial marker and count. The proof splits on whether the first call finds the marker. Either way, the marker is true after that call and a second application preserves its count. `loss_not_completion` checks that two lost acknowledgements cannot by themselves certify stage completion, even when the service already recorded an effect.

# Classify assumptions for completion

A process can leave the same state untouched forever unless the execution model says it eventually takes an enabled step. TLA+ expresses that scheduling assumption with weak fairness for the next-state relation. In this bounded workflow, each nonstuttering active transition consumes an attempt or advances a stage. Therefore a fair execution eventually reaches a terminal state. This argues for termination even if all attempts fail.

Completion is stronger. Reserve and charge must each receive an acknowledgement within their own budget. The restricted model permits an acknowledgement on any attempt and mandates it if the current attempt is the last available one. Drop and lost acknowledgement remain possible earlier. Weak fairness then rules out inaction forever on the last attempt. The restriction is a contract assumption, not a delivery mechanism. The unrestricted model allows a complete run of dropped messages and therefore cannot guarantee completion.

`with_ack_in_budget` proves that a trace containing an acknowledgement at a position within budget succeeds for the stage. Its induction removes the first outcome. An acknowledgement settles the result immediately, while either other outcome consumes a budget unit and uses the hypothesis on the remaining trace. `composed_ack` combines the corresponding hypotheses for two independent stage budgets. `late_ack_rejected` is a counterexample to an unqualified eventual-acknowledgement claim. A liveness theorem about a service requires both an environmental acknowledgement premise and a scheduling premise.

# Exhaust the finite model

The TLA+ module describes state changes, admissible outcomes and temporal claims. The checker verifies safety and termination in the unrestricted model. Given the last-attempt acknowledgement rule, it verifies completion under weak fairness. Two additional runs intentionally remove one premise at a time. The expected temporal violation is checked and the trace is retained. A false assumption can therefore be investigated as a concrete counterexample instead of appearing as a passing simulation with an implied guarantee.

The independent Go model explores nonstuttering histories and records terminal effects in CSV. It compares distinct reachable state counts with the checker at budget three. Go also explores budgets one and two. Deduplication for reachability and enumeration of histories answer different questions: many histories can reach the same state. Safety is checked at each visited state. The model archives separate counts for done, aborted and charged-before-abort. The comparison is an executable correspondence check for the specified settings. Lean proves the stated arithmetic and transition-model properties, with separate executable checks for the Go and TLC implementations.

For budget B, the total number of nonstuttering attempts is at most twice B. A direct enumerator has at most three successors per attempt and exponential worst-case history count. The reachable state space is much smaller because the attempt counter, phase and two effect flags suffice for future transitions. The script records both. This is useful when deciding whether to store all traces or use a state cache and retain only witnesses.

# Reproduce the local workflow

Run `bash code/check.sh` with Go, Java and the pinned TLA+ tools jar. Read `evidence/histories.csv` for replay outcomes and `evidence/checker.csv` for the liveness cases. The exact configurations and raw checker logs sit next to those files. Inspect the all-drop abort and a trace in which charge was applied but acknowledgements were lost. The kit performs local exploration of simulated request outcomes. It does not measure distributed retries, latency, real payment processing or probability of loss.

## Exercises

**Replay.** Start at reserve and lose two acknowledgements. How many recorded reservations exist, and why has the client not started charge?

**The charged abort.** Ack reserve, then lose every charge acknowledgement. Predict the terminal client state and recorded effects.

**The late reply.** With one permitted attempt, drop the request and append an acknowledgement afterward. Is eventual delivery enough for the declared guarantee?

**Scheduling.** Assume the final permitted attempt would be acknowledged, but allow infinite stuttering initially. What completion guarantee follows?

## Solutions

**Replay.** After the second lost acknowledgement the reservation is recorded once and the client is still in reserve. Go runs this witness after enumeration. `replay_idempotent` proves the model's stable-marker rule.

**The charged abort.** The client aborts with both effects recorded. The Go witness and archived paths expose the outcome. `loss_not_completion` establishes the distinction on a short acknowledgement trace. A production design needs an explicit reconciliation contract for such cases.

**The late reply.** A failure consumed the only permitted attempt. The later acknowledgement is outside the model's retry window. The Lean declarations `late_ack_rejected` and `limit_ack_succeeds` show the boundary cases, and the enumerator covers both bounded policies.

**Scheduling.** The workflow can remain at its initial state without taking any action. The no-fairness TLC run demonstrates the missing premise. Adding weak fairness and the acknowledgement guarantee produces the checked property. The two-stage arithmetic condition is formalized in `composed_ack`.

# Research question

How much additional state is needed to recover completion guarantees across process restarts? Extend the model with an explicit identity store, volatile state and two crash cuts around application of an effect. Compare a durable atomic marker with a volatile marker on an initially identical bounded corpus. Record the smallest trace that duplicates an effect or fails to report its recorded outcome. If the durable atomic-marker protocol exhibits either outcome under its stated recovery assumptions, its safety argument fails. Keep the resulting model evidence distinct from an experiment on a deployed service.
