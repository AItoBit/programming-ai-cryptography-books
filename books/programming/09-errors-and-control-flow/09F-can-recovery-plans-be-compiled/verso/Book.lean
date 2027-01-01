import VersoManual
open Verso.Genre Manual
#doc (Manual) "Can Recovery Plans Be Compiled?" =>
%%%
authors := ["AItoBit"]
%%%

# The step that the runbook forgot

An order service reserves inventory, charges payment, and
records a notification. Somewhere after payment, the execution
stops. A recovery procedure must restore inventory and reverse
the charge. Months later the workflow acquires an audit
reservation. The old runbook still names only payment and
inventory. Its final line can say done while the reservation
remains. The defect lies in the distance between the workflow
declaration and its manually maintained recovery plan.

You will write a compiler that turns a committed workflow
prefix into a list of compensation commands, compare it to a
handwritten plan, and model check the resulting protocol.
The exercises require basic Scala, lists and sets, and an
understanding of atomic state transitions. TLA+ represents
bounded schedules. Lean proves small algebraic facts about
the compiler. The native Scala experiment and independent
oracle test correspondence for the published inputs.

# Fix the contract before generating code

A workflow is a list of between one and four distinct effects
from stock, payment, audit, and notify. The order is declared
by the programmer. Notify requires stock and payment to have
been declared earlier. This simplified example uses reversible
resources: notify denotes a pending notification record, not
the possibility of unsending an external message. An
effect becomes live only after an atomic abstract step commits.
A failure boundary is a count of committed steps and is allowed
at zero, between two commits, and after the last commit but
before the success marker.

Each effect has one successful compensation that removes it.
The compensation engine checks that it removes only live
effects. The experiment assumes no duplicate execution,
durable knowledge of the prefix, no external mutation of the
state, and no additional failures inside compensation.
These are substantial hypotheses. A real service might call a
payment provider twice, recover a stale progress record, or be
unable to undo a completed notification. Those are new
semantics, not extra lines of the same proof.

# Derive the compiler

Take the first k effects of the declared sequence, and reverse
them. Stop after compiling this one committed prefix. There is
no reason for its generated code to mention a later uncommitted
effect. The reverse order generalizes the idea of popping a stack
of obligations. Even when two effects commute in the simple
set model, retaining this order helps preserve prerequisites in
a richer system. The provided checker proves cleanup of the set
of effects and checks the emitted order. It does not prove all
possible dependency graphs are invertible.

Consider stock, payment, notification with an interruption
after two steps. The prefix contains stock and payment.
Compensate payment, then stock. At interruption after zero
steps there is no compensation. At a success marker there is
no rollback and all declared effects remain live. By contrast,
an interruption before the marker can undo even a full prefix.
The book's Scala trace makes this distinction without assuming
that an execution with every individual effect is committed.

For the extended declaration, use stock, payment, audit,
notification. Abort after the third effect. The generated plan
contains audit, payment, stock. The original handwritten plan
filters its known reversal list by membership in the prefix.
It correctly skips a notification that never ran, but it
fails to see audit. Both algorithms consume the same observed
prefix and execute against an identical state. Their difference is
how they choose commands.

The compiler takes time and temporary memory proportional to
the visited prefix. Validation scans the declared list and a
bounded vocabulary. The exact complexity of the toy Scala
implementation reflects the collection operations it uses.
The independent oracle uses a complete small matrix of failure
prefixes. A future model admitting independent interleavings
grows with the number of possible schedules, which can be much
larger than the number of steps.

# Explore the bounded transition system

The TLA+ model initially chooses one of the two declarations.
An apply action appends its next effect to the live set. An
interrupt action freezes the count and creates a compensation
sequence. Each undo transition consumes the head of that
sequence and removes its effect from the live set. Abort is
allowed after that sequence becomes empty. A separate transition
seals full success. Finished states allow the same state to be
observed again.

The generated configuration checks that phase and data remain
well typed, that an abort leaves no live effect, and that
commit retains every declared effect. The manual configuration
must fail the clean-abort safety property and exhibit the
extension. The counterexample is evidence of a defect in the
specified policy under the stated inputs, not a claim about
all manually written workflows. The model does not check
liveness under adversarial retries. It permits infinite
stuttering and does not assert fairness.

The Scala lab enumerates 18 combinations of workflow, interruption
boundary and policy. The independent Python oracle checks the
command order as well as the residual effect set. On the two
extended boundaries that include audit, the legacy plan
leaves audit live. This is a software replay cross-check of
the handwritten-plan counterexample. It is not a randomized
sample, a benchmark or a claim about the probability of a
workflow failure.

```
bash code/check.sh
(cd lean && lake build)
```

Open the two TLC logs and compare their terminal dispositions.
The first must report a complete successful exploration. The
second must give an invariant violation, with audit present
in the witness. A missing executable or an unrelated model
error cannot serve as the negative result. The exact
Scala, Java, and checker provenance appears in the execution
evidence.

# Prove the support claim separately

The mathematical compiler in `Plans.lean` reverses a list
of identifiers. A residual effect is a member of the committed
list that is not a member of the compensation list.
Theorem `completeSupport` denies that for the reverse, because
list reversal preserves membership. `compiledOnlyCommitted`
reads the same membership fact in the other direction.
`reverseRestores` shows that reversing twice gives the
original list. The model of live membership assumes successful
compensation and does not implement I/O or distributed state.
Use the actual emitted programs and TLC transition checks for
additional, finite evidence about those implementations.

Garcia-Molina and Salem's original Sagas work treats long-lived
transactions broken into serial steps and compensating
transactions. The idea reconstructed here is the use of
semantic compensation, not physical restoration of every
past database state. The experiment is smaller. It has no
interleaving with other workflows, no persistent scheduling
service and no speculative external effects.

# Exercises with checked solutions

## Compile a proper prefix

Predict the result for the original workflow after payment.
Read the data file, run both policies, and compare the
printed sequences. Both emit payment followed by stock.
The later notify operation was not committed. Lean evaluates
the same list through `originalAfterTwo`. The Scala harness
and TLC both include boundary zero and full completion as
controls.

## Produce the smallest extension defect

After the third effect of the extended declaration, compare
the policies and inspect the model checker witness. Reverse
the prefix to get audit, payment, stock. The legacy path
has payment and stock only. In the identifier model,
`extendedAfterThree` computes the generated schedule and
`legacyMiss` establishes that identifier two remains live
under the legacy list. The full artifact includes both policy
configurations.

## Test a broken declaration

Try repeated stock or place notification before payment.
Explain why rejecting the file is preferable to issuing
compensation with an imaginary history. Duplicate names
violate the once-only abstraction, and notification before its
prerequisites violates the declaration contract. Scala tests
both refusals and also refuses an unknown effect and a
negative boundary. The support proof concerns known
committed lists and does not treat those parse errors as
recoverable program executions.

# A falsifiable extension

Does compensation compilation remain correct when a crash can
occur between a successful undo and recording its completion?
One candidate stores per-effect completion, another relies
on idempotent operations backed by deduplication keys.
Give the external operation and the state update separate
transitions. Inject both action orders and check whether
recovery can double a refund or leave one missing. A single
bounded history with the wrong refund count refutes the
naive protocol. The current model has no such transition.
That gap is the proposed experiment, not an inferred guarantee.

# Primary references

Hector Garcia-Molina and Kenneth Salem, [Sagas](https://www.cs.princeton.edu/research/techreps/598),
Princeton technical report 126-87 and SIGMOD 1987.
The [TLA+ tools release](https://github.com/tlaplus/tlaplus/releases/tag/v1.8.0)
provides the model checker used in the lab. The
[Scala CLI version guide](https://scala-cli.virtuslab.org/docs/reference/scala-versions/)
documents language version selection.
