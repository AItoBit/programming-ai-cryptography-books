import VersoManual
open Verso.Genre Manual
#doc (Manual) "Failure Semantics Across Async Libraries" =>
%%%
authors := ["AItoBit"]
%%%

# When a canceled request sends two messages

A search request opens a cursor, starts work and waits for results.
The client cancels. During cursor cleanup the connection fails.
The caller sees a connection failure and cannot tell whether its
cancellation arrived. Meanwhile a producer owned by another job
may still be running. A program that records just one flag called
canceled cannot describe what has happened.

This book builds a comparable experiment in Python asyncio,
JavaScript on Node and Kotlin/JVM coroutines. You should know
functions, exceptions, and the basic meaning of awaiting a
future. The experiment distinguishes a request to stop, an outcome
seen by an observer, retained errors and independent live work.
Every run closes its artificial fixture and drains the independent
worker.

# Compare causality before comparing runtimes

A schedule is a partial order over named phase gates. Wait until
the subject has reached its rendezvous. Then either release its
normal work, cancel it before release, fail its body after release,
or wait for completion and only then request cancellation.
The shared schedule also selects a cleanup policy and whether a
worker has independent ownership. A gate reports readiness
before the child awaits release, without an intervening suspension.
By the time the supervising continuation resumes, the work has
entered its waiting region.

Use each runtime's normal yield and cancellation mechanisms.
Python uses scheduled tasks, events and Task.cancel. The pending
task observes CancelledError at a suspension boundary. JavaScript
uses native promises and an AbortController. The signal sends a
reason to a listener and the listener rejects its waiting promise.
The implementation removes the listener as the operation ends.
Kotlin uses CompletableDeferred and Deferred.cancel. The subject
is an async child of a supervisor. The independent worker is a
different child of that supervisor. The supervisor gives the
experiment a place to collect errors without allowing a subject
failure to cancel the experiment itself.

There is no equivalence between an arbitrary Promise and a
cancelable task. Only a JavaScript operation that observes the
signal participates in this experiment. A successful late abort of
the signal cannot change the settled subject promise. In Python
the late cancellation request returns false, and Kotlin similarly
leaves the completed deferred result available. The case controls
for a common testing error, treating every issued request as
evidence of a canceled operation.

# Read the observed record

Record the scenario name, the observer's primary outcome, retained
errors, the number of finalizer entries, and whether an independent
worker is still pending when the observer returns. Retained
information can be a causal link, a list of grouped errors, or a
suppressed exception. These forms are logically different.
A finalizer entry records that its code began, even if the code
then failed. A pending worker is counted before the harness releases
and joins it. Pending does not mean a permanently leaked process.

In the plain schedule, successful completion leaves no error.
Early cancellation yields a canceled outcome with one finalizer
entry, and an injected body failure yields the body error. The
late control returns the successful value despite issuing the
cancellation request. The model's `plainIdentity` and
`lateDoesNotCancel` describe the selected abstract rules.

Now add a failing finalizer to early cancellation. The cleanup
exception replaces the primary outcome in all three programs.
Python attaches the previous cancellation as its exception
context. The plain throwing finalizer in the Node and Kotlin
adapters records only the new error. This tests the chosen
composition, rather than claiming that those languages have
no way to retain a second error. `replacementDominates` and
`contextDifference` separate the two claims about the observer.

To keep both a body error and a cleanup failure, use a structured
carrier. The Python adapter constructs an ExceptionGroup, and
Node uses AggregateError. Kotlin uses the JVM AutoCloseable
use operation. Its primary result remains the body failure and
the closing failure appears in the suppressed list. This
difference matters for retry logic that inspects only a
top-level exception type. `bothErrorsRetained` formalizes the
two normalized representations.

# Reconcile independent work

Start one separate worker and wait for its gate before launching
the subject. Cancel the subject. Observe that its own finalizer
enters, its observer reports cancellation, and the other worker
has not completed. Release the independent worker and await it
after recording the snapshot. No real-side-effect promise is
needed for this experiment. In a deployed system that worker
might own a cursor, a network request or a database mutation.
The caller needs either ownership and joining, a separate owner,
or a documented policy for reconciliation.

The theorem `detachedRemainsPending` describes the observation
rule for a known independent worker. It does not prove that
all cancellation behaves this way. Kotlin's independent worker
is still structured with respect to the supervisor. In Python
and Node the harness retains the task or promise explicitly.
The comparison isolates ownership relative to the subject.

# Reproduce and audit

```
bash code/check.sh
(cd lean && lake build)
```

The verifier drives seven schedules with each of the three engines
in three independent processes per engine. It compares each of
the 63 output rows against a separate expected file and retains
the last observed matrix. All asynchronous actions use handshakes.
The external timeout is a test failure ceiling, never an input
to the schedule. A failed or hanging run cannot count as a match.

The inputs deliberately small enough to inspect manually.
Each scenario allocates a constant number of gates, tasks and
error objects. The repeated processes take linear work in the
number of scenarios. This experiment does not measure CPU
latency, blocking cancellation, scheduler fairness, or the
frequency of failures in a service. Three fresh repeats check
one deterministic protocol, not a confidence interval for
production. Changing the dispatcher, adding a second cancellation
or delegating work to a thread can create new histories.

To turn one observation into a research question, inject a second
cancellation during a suspending cleanup. Compare ordinary
cleanup with a construct that protects it, while leaving the
launch ownership fixed. Competing hypotheses are that the
protection preserves cleanup completion, or that it merely
delays caller notification while a separate worker remains.
A trace of observer return, finalizer completion, and joined
workers can distinguish them. Reject any policy that reports
completion while a required resource remains live.

# Exercises with verified solutions

## Distinguish a late request from preemption

Compare the late and preempt rows. Both schedules request a
stop. In preempt, release is blocked when cancel reaches the
subject, so the observer sees cancellation and one finalizer
entry. In late, take the result first. No request can reverse
that completed observation. Both full code paths run in all
three adapters. Lean checks the late branch under its explicit
phase assumption in `lateDoesNotCancel`.

## Keep the closing error visible

Use the retain row after a body exception. In Python and Node,
inspect the group membership. Kotlin presents the original
body failure with one suppressed closing failure. These are
not the same exception types, but both descriptions retain
the two causes. Now compare the mask row, where Python context
still diagnoses cancellation after the cleanup error replaces
it. The executable fixtures and `bothErrorsRetained` record
the distinction.

## Make the unfinished worker observable

Run detach and inspect the pending bit before the explicit
drain. It equals one because the separate worker waits on its
own unreleased gate. A subject's exit cannot open that gate.
The harness releases it after observation. Read the full
adapter to locate that action. The Lean theorem formalizes
the ownership bit and leaves native gate behavior to the
correspondence test.

# Primary references

[Python 3.12 Task cancellation and task groups](https://docs.python.org/3.12/library/asyncio-task.html#task-cancellation)
specifies cancellation delivery to asyncio tasks.
[WHATWG DOM aborting activities](https://dom.spec.whatwg.org/#aborting-ongoing-activities)
defines abort signals and reasons. The
[Kotlin coroutine exception guide](https://kotlinlang.org/docs/exception-handling.html)
describes async, cancellation and aggregating exceptions.
The corpus fixes versions in its build and distinguishes
these runtime contracts from its explicit grouping adapters.
