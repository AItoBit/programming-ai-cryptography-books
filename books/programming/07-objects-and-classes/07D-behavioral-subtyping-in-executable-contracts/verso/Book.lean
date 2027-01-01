import VersoManual
open Verso.Genre Manual

#doc (Manual) "Behavioral Subtyping in Executable Contracts" =>
%%%
authors := ["AItoBit"]
%%%

# A client that asks twice on purpose

A bounded stack accepts an item whenever it has room. An engineer proposes a
subclass that suppresses adjacent duplicates. The method still has the same
name. The subclass still satisfies the compiler's inheritance rules. Can the
old client substitute the new stack?

The answer becomes clear when the client deposits the value 7 twice, then
pops it once. A stack of events distinguishes one occurrence from two even
when their values agree. After the pop, the expected stack still holds a 7.
The duplicate-eliminating implementation already discarded the other event.
This is an observation a client can make using only the original interface.

We will give that interface an executable contract in Eiffel, implement an
audit counter that preserves it, and execute the duplicate counterexample.
Lean 4 states and proves the corresponding facts on mathematical sequences.
A reader should know list operations, dynamic binding, and the logical
difference between an implication and its converse.

# Choose an abstraction clients can observe

Represent the abstract state by a positive capacity and a finite sequence of
integers listed from oldest to newest. The newest item is the top of the
stack. The invariant is that the length is at most the capacity.

An append is legal when length is strictly below capacity. It preserves
capacity and replaces the sequence by the entire old sequence followed by
one occurrence of the supplied value. The postcondition implies that length
increases by one, the new top is the value, and the entire old sequence
survives as a prefix. Each part matters. A count-only contract would permit
rewriting earlier entries. A top-only contract would permit discarding the
new occurrence whenever it equals the old top.

A pop is legal when the sequence is nonempty. It preserves capacity and
keeps the prefix whose length is one less than the original sequence.
The interface rejects out-of-domain calls rather than giving a best effort
meaning to overflow or underflow. The state observer returns a detached
snapshot. A client may modify that snapshot without accessing the mutable
representation owned by the stack.

# A rule for substitutions

A caller typed against the base interface meets the base precondition.
An implementation refinement must accept every call the base accepts.
It may admit additional valid calls, but that creates no new obligations
for an existing base client. The postcondition has the opposite direction.
Whenever the base precondition holds, each subtype outcome must satisfy
every base guarantee after projecting its internal state to the base model.

An audited stack adds a count of successful insertions. The base state
projection forgets that counter. The audited operation has the same
precondition, invokes the base append, and adds an audit guarantee.
Popping retains the audit count. Because the counter is a fixed-width
unsigned integer, its next value is the successor until it reaches
2^64 minus 1, where it saturates. The audited subtype can still accept a
base-legal append after saturation. Rejecting that append to protect its
audit count would add a precondition the base never imposed.

This is sequential functional refinement. We fix the operations that a
base client can call and the state those operations can observe. Such a
proof alone says nothing about exception safety after resource exhaustion,
race freedom, timing, or garbage collection. An interface that promises
these behaviors needs a model that includes them.

# Make old state genuinely old

The executable implementation stores a mutable `ARRAYED_LIST`. A postcondition
can refer to the old count or old capacity because each is copied as a value
at the call boundary. A mutable object reference could instead point to
the very sequence the method changed. Capturing that reference would
fail to establish that the earlier prefix still agrees. The snapshot
observer calls `twin` on the arrayed list and the element type is an
integer. The old snapshot therefore has distinct list storage and the
copied integer elements remain valid for comparison after the command.

The book checks the old sequence without relying on an arrayed list's cursor.
An append must start with that snapshot, and the new sequence after a pop
must be a prefix of it. The checks first ensure the prefix has an admissible
length, then compare entries by position. A loop can stop when it finds
a mismatch. The postconditions call the original observers and add facts
about inherited state that remain meaningful under dynamic dispatch.

The `AUDITED_STACK.put` feature calls `Precursor` to perform the ordinary
base command, and its `ensure then` adds the audit guarantee. Eiffel's
inherited assertion rules preserve the base guarantees. The failing
subclass merely changes the implementation. Its inherited postcondition
remains a testable obligation even though it writes no extra assertion.

# Derive the guarantees in Lean 4

In the proof library [`BehavioralContracts.valid`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L8) relates capacity and
length, [`BehavioralContracts.putPre`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L11) encodes room, and
[`BehavioralContracts.putPost`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L13) encodes the exact new sequence. The pure
append has the specified contents by definition. Its length is the old
length plus one, so the strict precondition establishes the upper bound.
Capacity remains positive because the operation copies it unchanged.
These steps prove [`BehavioralContracts.putPreserves`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L19).

For a pop, [`BehavioralContracts.popPreserves`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L35) takes precisely the prefix
of length old length minus one. This length is at most the old length.
In a nonempty list the subtraction removes exactly one, so the pop
postcondition and the capacity invariant hold. Without nonemptiness,
subtraction on natural numbers lands at zero and fails the assertion about
the change in length. The hypothesis is essential.

The audited implementation constructs a new state with the same abstract
base operation and an independent metadata function
[`BehavioralContracts.bump`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L52). The equality of the base projection is
definitional. Thus [`BehavioralContracts.auditedRefinesPut`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L59) and
[`BehavioralContracts.auditedRefinesPop`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L64) reuse the correctness theorems
without mentioning metadata. For an initial counter within range,
[`BehavioralContracts.bumpCase`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L69) proves that the new count is the minimum of
the cap and the old count plus one. From below the cap, the increment fits.
At the cap, the alternate branch retains the value.

The implementation checks the same observations with Eiffel contracts.
The Lean theorems are about the mathematical sequences and metadata,
rather than compiled Eiffel, storage aliasing in a runtime, or the order
in which the compiler evaluates assertions.

# A discriminating counterexample

Start with capacity two and an empty stack. Call put with 7, then call put
with 7 again. The state before the second call has length one, so the base
precondition holds. The broken subtype sees the same value as the previous
top and returns. Its state is still a one-element list. The base
postcondition demands two elements and fails.

[`BehavioralContracts.exerciseBroken`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L83) proves the precondition, the precise
state returned by the broken operation, and the negation of the base
postcondition. The exact witness only depends on one available slot and
two identical inputs. In Eiffel, the observed trace printed the one-item
state and then exited with the inherited `appended_one` postcondition
violation. The caller used a variable typed to the base stack. This
directly demonstrates the behavioral failure under dynamic binding.

There are two principled revisions. If duplicates encode distinct events,
append both. If duplicate suppression is the abstraction the service
needs, provide a new interface with set-like semantics and require that
its clients accept those semantics. Returning successfully from a stack
append while doing neither leaves the contract false.

# What the checks cost

Let the current length be n and assume ordinary arrayed list access to an
entry costs constant time. The storage reserves the capacity during
construction. A legal append or pop performs a constant-size mutation
with assertions set aside. In the as-tested configuration, capturing a
snapshot copies n integers and checking the prefix can read n entries.
The enabled contract builds thus take linear time and additional temporary
space per mutation. The audit update is constant work and uses one fixed
counter. Elapsed time and allocations were not benchmarked. An assertion
build and one with assertions deliberately disabled implement the same
valid operations, but they detect failures differently.

# Laboratories with worked solutions

## Exercise 1 · Preserve two equal events

Give the state of a capacity-three audited stack after appending 7, 7 and
minus 2. Mutate a separately returned snapshot, pop once, and append 5.
Report the final contents and audit count.

**Hint.** Snapshots are detached and pop is not an insertion.

**Solution.** After the first three commands the stack contains 7, 7 and
minus 2. Wiping the copy leaves that state unchanged. A pop leaves two
sevens. Adding 5 gives the list 7, 7, 5 and the audit count is four.
[`BehavioralContracts.exerciseAudit`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L94) checks the abstract trace. The
complete Eiffel command client records every intermediate state and the
runner compares it against the handwritten CSV.

## Exercise 2 · Break the subtype with a legal call

Find the first failing step when the same integer is appended twice to a
capacity-two duplicate-dropping stack. Determine who broke a promise.

**Hint.** Check the room condition first, then compare the before and
after contents regardless of whether the top changed.

**Solution.** The first append creates a singleton and leaves room for one
more. The second call is legal. The override returns with the singleton
unchanged, so its inherited count promise fails. The assertion names the
broken postcondition, not a failed obligation of the caller. The proof
is [`BehavioralContracts.exerciseBroken`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L83), and `code/check.sh` runs
`contracts broken` to check the exact diagnostic and verify the prefix
of the rejected trace.

## Exercise 3 · Test the domain and protect the audit count

Try appending to a full plain stack and popping an empty one. Compare
those failures with the duplicate counterexample. Then test the audit
function just below its maximum and at the maximum.

**Solution.** Full and empty inputs violate different preconditions.
Neither reaches a successful body. The earlier counterexample starts
with a valid call and ends with a failed postcondition. Saturating
increment returns the largest representable value in both requested
edge cases. It keeps a base-legal append available regardless of the
audit count. [`BehavioralContracts.exerciseBounds`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07D-behavioral-subtyping-in-executable-contracts/lean/Contracts.lean#L99) checks the mathematical
fixtures. Eiffel runs the two failing commands separately and tests both
audit edge values as executable check assertions.

```
GOBO=/path/to/gobo bash code/check.sh
cd lean && lake build
```

# Evidence and a question that can fail

Gobo Eiffel 26.12.31+5b803da compiled and executed the version in this
volume on x86-64 Linux. The project uses its FreeELKS standard library
and explicitly enables preconditions, postconditions, invariants and check
assertions. The positive trace, three violation categories and audit edge
checks came from running the executable. Lean 4.19.0 compiled the library,
and the audit records every public theorem's kernel dependencies. The
fixtures compare specific commands and outcomes. They do not exhaust all
valid Eiffel execution traces.

A concrete next question is whether testing history-sensitive clients finds
more invalid substitutions than isolated contract calls. Define a set of
deliberately broken variants and a fixed test budget. Compare bounded
sequence exploration against independent calls from sampled snapshots.
Record the first safe client sequence that distinguishes each variant.
If the sequence budget detects no additional mutants, the proposed
advantage is unsupported in that model. A fairness threat is duplicate
coverage from the generator itself, so report distinct starting states
and trace lengths as well as overall detection rate.

# References

B. H. Liskov and J. M. Wing, [A Behavioral Notion of Subtyping](https://dl.acm.org/doi/10.1145/197320.197383),
ACM Transactions on Programming Languages and Systems 16(6), 1994.
This volume reconstructs a small instance of the behavioral viewpoint in
a stack model, with explicit state and a finite counterexample.

[ECMA-367, Eiffel Analysis, Design and Programming Language](https://ecma-international.org/publications-and-standards/standards/ecma-367/)
is the language standard. The Eiffel tutorial's
[Inheritance and Contracts](https://www.eiffel.org/doc/eiffel/ET-_Inheritance#Inheritance_and_Contracts)
explains the inheritance of assertions in base and descendant features.

[Gobo Eiffel project and compiler](https://github.com/gobo-eiffel/gobo)
and its [26.12 release](https://github.com/gobo-eiffel/gobo/releases/tag/gobo-26.12)
document the implementation used for the executable assertions.
