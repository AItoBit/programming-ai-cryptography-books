import VersoManual
open Verso.Genre Manual
#doc (Manual) "Proving Cleanup on Every Exit" =>
%%%
authors := ["AItoBit"]
%%%

# An exception leaving two open scopes

A program locks a table, opens a temporary handle, and discovers
that its input is invalid. A handler would like to retry the
operation. If the table is still locked or the handle remains
open, retries can fail for a reason unrelated to the input.
A successful result from the handler could even hide the leak.
We need an argument about both exits from a block.

You will implement a tiny language in Lean 4, give its terms
an executable semantics, and prove that every evaluation restores
the caller's resource stack. Read algebraic data types, lists,
and recursive equations before starting. The technical proof uses
induction on syntax. You can trace the first examples without
prior tactic experience.

# Separate control flow from resource effects

A term can do nothing, raise a numbered exception, sequence
two terms, protect a body with a handler, or enter a resource
scope identified by a natural number. There are no loops,
shared threads or first-class continuations. Structural recursion
therefore covers all evaluations of this syntax. There are two
possible outcomes, normal completion and a raised exception
carrying its code.

The evaluator returns the outcome and an ordered list of resource
events. It emits one acquisition and one release around the
events of a scope. Throwing an exception alone emits no resource
events. Sequencing stops when the first subterm raises. Otherwise
it appends the second subterm's events and reports its outcome.
The handler is the dual choice. It runs only when its body
raises, and its outcome then becomes the result.

The release operation of a scope is unconditional in this
semantics. It terminates, succeeds, releases the named resource,
and does not throw or alter the body's outcome. A resource
acquisition succeeds before the body starts. These are modeling
assumptions, not promises about file descriptors or locks on an
arbitrary platform. If an acquisition can fail, a different rule
must explain which event has happened before the exception.
A finalizer failure needs a rule deciding which exception is
reported and which resource obligations remain.

# Evaluate a nested failure by hand

Take scope seven around scope three around an exception
with code eleven. Entering emits acquisitions seven then
three. The innermost throw determines the outcome. The
cleanup of scope three runs before the cleanup of scope seven.
The final report raises eleven and has events acquire seven,
acquire three, release three, release seven.

Place a handler outside both scopes, and let it enter scope
four and finish normally. By the time scope four is acquired,
the inner and outer scopes have already released their resources.
The whole term now completes normally, but the trace still
records the releases. Logging only the final outcome would
lose this information. A second variant runs a handler that
raises code twelve. Its own cleanup still runs and twelve becomes
the final status. These examples are evaluated in the code
and checked by `exerciseNested`, `exerciseRecovery`, and
`exerciseHandlerFails`.

The tag is an abstract name, not a physical address. The
checker uses a stack of tags. It accepts one release exactly
when the stack is nonempty and the top tag matches. Popping the
wrong tag fails immediately, even when the multiset of release
tags will eventually equal the multiset of acquisition tags.
A repeated tag still has an ordinary stack position. A real
interface with aliased resource identifiers needs stronger
identity guarantees before transferring the result.

# Compose two histories

The function `walk` executes a list of resource events over
an inherited stack. It returns the resulting stack or failure.
The first lemma, `walk_append`, says that walking a concatenated
trace is the same as walking the first trace and then the second
from the intermediate stack. If the first walk fails, the
second never runs.

For the proof, induct on the first list of events. An empty
list leaves the input stack alone and starts the second list.
An acquisition pushes its tag and uses the induction hypothesis
with that changed stack. For a release, split on the stack.
An empty stack fails on both sides. If a top tag exists, split
again on the equality test. A mismatch fails immediately on
both sides. A match pops and applies the induction hypothesis
to the shorter stack. Notice that the stack must be generalized
before induction to allow it to change.

# Restore the caller's stack

The main theorem `balanced` proves that for every program
and every inherited stack, walking the emitted events succeeds
and returns that very stack. The result entails balance and
proper order. It says more than absence of a net leak from an
empty stack because it also preserves the caller's resource
context.

The cases for skip and throw are immediate because they emit no
events. For sequence, inspect the first outcome. A raise leaves
only the left trace and invokes its induction hypothesis. A normal
outcome appends a second trace. Use `walk_append` and both
induction hypotheses. Both halves start and finish with the same
inherited stack. In the handler case, normal completion keeps
the body trace. A raise runs the handler after the same stack
has been restored by the body's induction hypothesis.

The scope pushes one tag. Apply the body induction hypothesis
with the enlarged stack. The return stack still starts with
the pushed tag. The scoped release therefore matches and
recovers the original stack. The proof does not need to examine
whether the body raised. This is the point of emitting finalization
on both exits. The companion theorem `outcomeUnchangedByCleanup`
records that the scoped result carries the body's outcome
unchanged, and `sequenceStopsAfterThrow` states its explicit
exception hypothesis.

Evaluating a term visits at most its number of syntax nodes.
Each scope emits two events. A recursive implementation
that concatenates lists may recopy a prefix at several
enclosing nodes, and can take quadratic time in a deeply
nested term. Walking the final list is linear in its event
count with unit-cost tag comparisons. The trace checker uses
a list representing the maximum active nesting depth. An
accumulator or a difference list could avoid repeated copying
but would need a proof that it preserves the event order.

# Run a bounded test and a fault experiment

```
bash code/check.sh
```

The executable enumerates a finite grammar at depth two.
It uses two leaves, two scope tags and both binary constructors.
It applies each term's report to three initial stacks,
including one whose tags also occur in generated scopes.
The result is 1266 checked trace executions for 422 generated
terms. Some generated positions repeat smaller terms, so
the count is of input positions, not distinct syntax trees.
The CSV records the index, stack, outcome and number of events.
All rows restore their inherited stack. This is a test of the
executable, while the induction theorem covers every finite term
of the modeled language.

The mutation deletes the first scope release. With a successful
body in a single scope, the trace checker returns a well-formed
but nonrestored stack. In the nested failure, the next release
tries to pop the wrong tag and fails. A test that merely checks
the absence of a stack error would miss the first mutant.
The oracle therefore compares the returned stack with the
original as well as refusing impossible walks. A third mutation
interchanges two release tags and is rejected.

The corpus does not validate a foreign runtime, its compiler,
or resource ownership beyond the modeled rules. A falsifiable
follow-up permits cleanup itself to raise. Track the body
outcome and the cleanup outcome separately. A policy claiming
both are preserved fails when it records only the final
exception code for a run with distinct exceptions. Compare
the trace and outcomes under at least two precedence rules
before attempting a revised theorem.

# Exercises

## Trace two nested scopes

Write down the events and final status when scope seven runs
scope three and the inner body raises eleven. Then replace the
inner throw with normal completion and predict what changes.

## Catch and fail again

Protect the throwing nested scopes with a handler that completes
normally under scope four. Then study a handler that raises
another exception. Decide whose scope releases precede each
handler's acquisition. Explain why checking the final status is
insufficient.

## Test the assumptions instead of assuming them

Remove the first finalizer from a single scope. Then remove the
first finalizer from the nested exception. Predict whether the
checker succeeds and whether it restores the caller's stack.
Try the wrong release order even though every tag occurs
exactly twice.

# Solutions

The first program acquires seven and three, then releases
three and seven. Its outcome is raised eleven. Normal return
would change the outcome and leave the same resource trace.
Use `exerciseNested` for the first run and the two scope rules
to derive the normal case. In either case `balanced` can
start from a nonempty caller stack and restore it.

A handler executes after the entire failed body's trace.
Thus the inner and outer acquisitions of the body are popped
before the handler acquires four. The final status is normal.
For the second example the code uses tag two and exception
eleven in the body, followed by tag six and exception twelve
in the handler. The trace releases two before it acquires
six, then releases six and reports twelve. Both expected
reports are checked in Lean and printed by the executable.
A missing release can produce a normal or raised status
without the promised resource behavior.

Deleting the only finalizer leaves tag seven on the caller's
previously empty stack. Deleting the inner release leaves
tag three on top when the outer release requests tag seven,
so the walk fails. Reversing the release order independently
produces a mismatch for the same reason.
`exerciseCleanupFault` and `exerciseIncorrectOrder`
prove the given results. Run the separate mutation tests in
`lean/Run.lean` for the complete executable check.

# References

The [Lean 4.19 language reference](https://lean-lang.org/doc/reference/4.19.0/Definitions/Recursive-Definitions/)
documents structural recursion. The [Java SE 21 language specification](https://docs.oracle.com/javase/specs/jls/se21/html/jls-14.html#jls-14.20.2)
gives a comparison point for abrupt completion of a finalizer,
which the simple scope semantics deliberately excludes.
The [Rust destructor reference](https://doc.rust-lang.org/reference/destructors.html)
documents drop scopes and circumstances where destructor
execution is bypassed. Those behaviors require their own
operational assumptions before applying a balance theorem.
