import VersoManual
open Verso.Genre Manual
#doc (Manual) "Can a Scheduler Predict Stragglers?" =>
%%%
authors := ["AItoBit"]
%%%

# Give the slow job a head start?

A batch starts with ten jobs. Nine finish quickly, while an
outlier begins near the end and keeps the batch alive. If
the scheduler knew which job was long, it might start that
job earlier. But estimates can become stale. A rule that
always favors predicted-long jobs may keep short requests
waiting, even while the batch finishes sooner. Improving
the last completion and improving the tail seen by a client
are not the same engineering objective.

You will train a small class-based predictor on an earlier
synthetic workload and evaluate two scheduling rules on
later traces. The Go and Python programs implement the same
discrete event contract independently and must produce the
same complete dispatch sequence. You need basic arithmetic
means, priority policies, and an understanding of queues.
There is no hardware performance claim in this study.

# Freeze a model before replay

Each task has an identity, a release tick, one feature
label, a preferred worker, and a positive service demand.
The training set has completed tasks recorded before any
test arrival. For each feature label, estimate duration by
the integer part of the mean of the training demands for
that label. Use the global training mean for an unknown
label. The schedulers get test releases and labels, but only
the simulator uses the current task demand to decide when
its worker becomes free. Never refit on the test tasks.

The generator supplies steady arrivals, bursts, and a
phase with changed service times. The train and test rows
are constructed, not taken from a service. Their separation
tests the temporal procedure, not population representativeness.
Some later jobs use a novel class to exercise the fallback
mechanism. In the drift case, classes that were fast in
training can become slow, and labels once associated with
long jobs can become fast. A large prediction error in
that phase can remain invisible during training.

# Run both schedulers with identical events

Four workers run non-preemptive tasks. Advance time to the
next arrival or worker availability. At a tick, admit all
released jobs before polling idle workers in fixed rank order.
A worker can run at most one task. If job i starts at s and
takes d ticks, the worker becomes free at s plus d. Recording
that future tick is not a claim that the task has already
finished at dispatch. The simulator can stop dispatching
when every job has been placed and still infer the latest
completion from assigned finishes.

The work-stealing baseline lets a worker remove its newest
ready home task, LIFO. If it has no ready home task, it visits
other workers cyclically and takes the oldest task from the
first nonempty victim queue. There is no cost for a probe or
a move in the model. The predictor chooses the ready task with
the largest frozen estimate. Ties choose the earlier release
and then smaller identity. When the oldest ready task has
waited at least 24 ticks, it takes precedence over all
estimates. Apply this aging rule at dispatch, not while all
four workers are busy.

A simple hand trace shows the role of the guard. Give an
older task identity two a waiting age of 24 and estimate three.
A newly released job with identity nine has estimated
duration 15. At a free worker the guard selects identity two,
despite its lower estimate. Earlier than the threshold,
the predictor would choose nine if these are the only
two candidates. The policy does not cut off a running job,
so it supplies no maximum waiting-time bound.

The task selection implementation scans the pending worklist
and the event finder scans remaining releases and worker
times. For n tasks and a fixed team, the worst-case cost
is quadratic in n after the initial sort. The output
uses linear space. Priority queues by release, seniority
and estimate can reduce searching, with an extra correctness
burden over ties and stale pointers. This lab uses simplicity
so reviewers can reconstruct each choice.

# Audit dispatch before comparing outcomes

```
bash code/check.sh
(cd lean && lake build)
```

The fixture generator supplies 60 training jobs and three
later cohorts of 96 jobs. The simulators each make 576
dispatch records, across three workloads and two policies.
Compare the full CSV byte for byte. Independently check one
use of every test identity, unchanged service data, no start
before release, no start on an occupied worker, and finish
equal to start plus demand. The negative probes duplicate an
identity, change one home to an out-of-range worker, and put
a test release inside training. Both tools must reject these
before writing any result.

The proof `noAnticipation` establishes that a modeled start
at the maximum of release and availability cannot precede
release. `noOverlap` gives the analogous worker bound.
`positiveDuration` establishes that a positive task finishes
strictly after its start. `agedWins` records the priority
selector under the overdue premise. The executable searches
only ready tasks and implements a larger event loop than
this mathematical kernel. Trace validation supplies finite
evidence of that correspondence, not a proof for native
runtime behavior.

# Define tail completion and starvation precisely

A response-time observation is finish minus release for one
job. Report the nearest-rank 95th percentile, the makespan
from the first release to the last finish, and maximum
time between release and start. For the starvation proxy,
count waits of at least 24 ticks. A large value helps identify
unfairness under the finite workload. It does not show a
task that would remain unserved forever under an infinite
arrival sequence. The model contains only a finite workload
and every identity must be dispatched.

Use the recorded absolute error sum to check whether the
frozen duration model has degraded. It is independent of
scheduling decisions because both policies receive identical
jobs and frozen predictions. Compare weak and strong policies
at the same offered load and service demand. Dispatch costs,
thread synchronization, machine contention and measurement
jitter are not represented. This study does not sample
processor time or infer a speedup for a deployed service.
The observations are numerical facts about the selected
synthetic traces and deterministic common rules.

# Exercises and checked solutions

## Fit the small predictor and handle novelty

If a class has total measured demand 17 from five training
jobs, its integer estimate is three. An unseen class with
fallback eight receives eight. `exerciseFit` checks both
calculations. Run the fixtures and inspect the novel class
entries in the traces and dispatch rows. The native fit uses
training labels only, even if a novel test class occurs
repeatedly.

## Keep an old task visible

At age 24, the oldest ready job wins over a much larger
estimate. `exerciseAging` computes the choice for IDs two
and nine. Follow the complete priority branch in both
simulators. No aging rule can move a currently running task
out of the way, so the recorded queue wait can exceed 24.

## Check release and availability separately

A job released at tick 500 has a selected worker free at
510 and duration seven. Its earliest start on that worker is
510 and its finish is 517. `exerciseAvailability` checks
both numbers. Native replay verifies each accepted dispatch
against its own preceding finish. An interesting negative
control presents a release earlier than the end of training.
The run must refuse the trace before inspecting its merit.

# Ask a question that could fail

Does predicted-long-first with aging improve batch makespan
without worsening tail turnaround under a later shift?
One explanation is that the estimates identify genuinely
long jobs early. Another is that the guard mostly neutralizes
the prediction when the queue becomes congested. Compare
the current model to a shuffled-label control and a truly
nonpredictive longest-known-queue baseline. Keep the train
boundary fixed, vary arrival bursts and feature drift, and
collect independent temporal cohorts. Reject the first
explanation if shuffled labels give similar benefits and
the same threshold-exceedance count. Only a separate native
benchmark can evaluate actual scheduler overhead.

# Primary references

Dean and Barroso, [The Tail at Scale](https://research.google/pubs/the-tail-at-scale/),
Communications of the ACM 56(2), 2013, motivates reporting
tail behavior alongside aggregate completion.
Blumofe and Leiserson, [Scheduling Multithreaded Computations by Work Stealing](https://www.cs.utexas.edu/~venkatar/sys_perf_analysis/ws_theory.pdf),
JACM 46(5), 1999, analyzes a randomized algorithm under
different structural assumptions. This fixed cyclic
work-stealing baseline is not a reproduction of that theorem.
