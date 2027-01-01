import VersoManual
open Verso.Genre Manual
#doc (Manual) "What Makes a Queue Linearizable?" =>
%%%
authors := ["AItoBit"]
%%%

# Did the item arrive before the empty result?

A producer enqueues seven, and a consumer reports an empty
queue. If the empty response arrives while the enqueue is
still in progress, a legal account can place the consumer
first. If the enqueue has returned before the consumer starts,
that account is impossible. The observed values are identical
in these stories. The time relation changes the verdict.

This book builds a validator for short, complete histories
of an initially empty FIFO queue. You need lists and simple
Rust enums, and familiarity with propositions and induction
for the formal chapters. The checker returns an actual serial
witness when it accepts a history. An independent reference
tries all permutations and checks the returned order. Lean
proves soundness of a certificate algorithm in a stated model.

# Separate the serial specification and real time

A logged operation has an input, a returned value for a pop,
an invocation tick, and a response tick. Each invocation
must strictly precede its own response. A push appends to
the queue and returns no value. A pop on an empty queue
must report no item; otherwise it must return the oldest
item and remove it. Equal payloads represent different
positions in the queue, even though their return values
coincide. Use indices to identify operation occurrences.

Define a real-time edge from operation A to B if A responds
strictly before B starts. Equal ticks across different calls
do not create an edge in this model. This convention makes
tied ticks weaker evidence than a logging system that
records a total ordering of actual events. Do not silently
switch between the two contracts when comparing histories.
We assume a complete single-object trace and an empty initial
state. Pending operations, dropping incomplete responses, or
an object inherited from another interval require extra
rules beyond this lab.

A serial witness is a permutation of operation occurrences
such that each real-time edge points to a later position.
Run the FIFO specification along this permutation and require
every recorded pop to match. These two checks are independent.
An order could satisfy all timing edges and still read the
wrong item. It could equally have valid queue behavior but
violate a completed-before-start constraint.

# Work the small examples by hand

Enqueue seven has interval zero through five. An empty pop
has interval one through six. The intervals overlap and the
pop can be first, so a witness is the order one, zero using
zero-based input indices. Its final queue has one item,
seven. For the version in which enqueue finishes at tick one
and the empty pop starts at tick two, the same candidate order
violates real time. The other possible order demands a
nonempty pop. The tool must reject the second trace.

Consider enqueuing two before enqueuing one in the log, with
overlapping time intervals. Suppose a later pop returns one
and a subsequent pop returns two. A legal order can enqueue
one first despite the list order of invocations. Comparing
only invocation order would reject this trace incorrectly.
Conversely, when the enqueue intervals do not overlap, a pop
returning the newer item first is an explicit FIFO violation.

# Search only prefixes that still make sense

Start with the empty queue and all input indices pending.
A candidate is enabled if no pending operation finished before
it began. Equivalent phrasing: the candidate's invocation is
at or before the response of every pending entry. Its own
interval is valid by input validation. For every enabled
candidate, copy the abstract queue and try the operation.
Reject the branch if the returned value disagrees. Otherwise
remove that occurrence from the pending list and continue
with the updated queue. Alone, neither the eligibility check
nor the queue operation is an acceptance rule.

At each recursive call there is one fewer pending operation.
The empty pending list is the successful base case. Every
reported witness comes from the successful branches, with
exactly one removed occurrence per step. To see why search
does not miss a valid witness in the bounded model, take the
first operation of any valid witness. It has no predecessor
among pending operations, and its behavior must pass the FIFO
check. That branch is considered. Repeat with the suffix.
The resulting argument is a completeness argument for
the stated search, rather than a theorem that a finite test
suite characterizes a real concurrent implementation.

If all operations overlap and many prefix checks pass, the
search can approach factorial work. Cloning pending and queue
buffers and scanning predecessors adds a factor linear in
history length per candidate. Holding buffer copies across
depth gives a quadratic worst-case bound on live search
storage for these bounded traces. The maximum accepted input
length is eight. A memo table keyed by pending identities
and observable queue contents can avoid revisiting some
states, but may increase memory substantially.

# Connect the witness to the Lean validator

The executable reports original indices. The proof-oriented
validator uses positions in a shrinking list. To translate,
find the next original index in the current list, record its
current position and remove it. Function `pick` returns a
selected occurrence and the list with that occurrence removed,
or no result if the position is out of range. Function
`step` implements the serial queue. The real-time eligibility
predicate is named `ready`. The Lean relation `Legal`
requires a successful selection, eligibility, a successful
state transition, and a legal suffix. It reaches the finished
constructor only at the empty history and empty certificate.

The proof `checkSound` follows the certificate list by
induction. For an empty certificate, the executable can
return a queue only if the pending list is empty. The base
constructor then uses that queue. For a nonempty certificate,
a position outside the pending list cannot succeed. Otherwise
take the candidate and examine eligibility and the result of
the FIFO transition. Invalid branches yield no queue. A
successful branch yields a successful check on the suffix,
so the induction hypothesis supplies the legal remainder.
The extension rule prepends the operation. Lemma
`noEarlierPredecessor` spells out what real-time eligibility
provides for each pending operation.

This proves legality in the abstract list model. The native
Rust checker has a separate witness replayer, and the Python
oracle independently enumerates total permutations and checks
global precedence edges. Neither is an automatic refinement
proof that the Rust binary implements the Lean kernel model.
The two forms of evidence answer different questions.

# Run a corpus with both outcomes

```
bash code/check.sh
(cd lean && lake build)
```

Read the fixture grammar in the Rust parser. Each row is a
case name and its semicolon-separated intervals and actions.
The Python oracle generates overlapping, nonoverlapping,
empty, duplicate-key and impossible FIFO cases and exhaustively
enumerates the candidate orders in each generated trace.
It validates the Rust decision and, when present, every
returned witness independently. It also injects reversed
intervals, unknown operations, histories above the bound and
duplicate case identifiers. The Rust replayer rejects a
witness forged by appending a repeated occurrence.

This is an observational tool. The experiments do not measure
device performance or the probability that a queue is
incorrect. A useful follow-up compares two memoization keys,
one keyed by remaining operations and queue contents and a
coarser one that keeps only the remaining operations. Search
small ambiguous histories for two prefixes with the same
remaining operations but different queue heads. A disagreement
with the permutation oracle disproves the coarse key's
soundness. Keep storage cost and state-count changes separate.

# Exercises and solutions

## Reverse the empty pop

Use the overlapping enqueue-and-empty-pop example. The
order one, zero is legal. The replay pops an empty queue
before introducing seven. The case named overlap retains the
native witness and `exerciseOverlap` calculates the final
state for the corresponding shrinking-list positions.

## Forge a plausible but illegal order

Repeat that order with the earlier completed enqueue. Its
response tick is before the pop begins, so it is a pending
predecessor. The certificate fails before consulting queue
contents. `exerciseForged` computes rejection and the native
corpus independently enumerates both possible orders.

## Check the degenerate history

Supply the empty case. The empty certificate consumes every
operation because there are none. The resulting queue remains
empty, as `exerciseEmpty` verifies. The Rust checker prints
accept with an empty order. Appending a position after that
must fail because it selects from an empty pending list.

# Primary references

Maurice Herlihy and Jeannette Wing, [Linearizability: A Correctness Condition for Concurrent Objects](https://cs.brown.edu/people/mph/HerlihyW90/p463-herlihy.pdf),
ACM TOPLAS 12(3), 1990, separates sequential object behavior
from real-time ordering. This lab uses a bounded complete
history fragment of that model. The
[Rust VecDeque documentation](https://doc.rust-lang.org/std/collections/struct.VecDeque.html)
describes the native queue container.
