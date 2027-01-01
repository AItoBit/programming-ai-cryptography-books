import VersoManual
open Verso.Genre Manual

#doc (Manual) "Memory You Can Account For" =>
%%%
authors := ["AItoBit"]
%%%

# One buffer, one accounting rule

Imagine an editor that constructs a line from short pieces. Each piece needs
temporary storage until the editor has copied the finished line elsewhere.
Individual frees would give that temporary data many different lifetimes to
track. Here all pieces share a single lifetime. We allocate from one fixed
array, then reuse the whole array at once. You will build this arena in C
and Rust and verify its map, its refusal to overrun capacity, and the meaning
of resetting it.

You should know arrays, assignment, integer addition and subtraction,
and how to run a compiler. The first lab tracks six bytes on paper.
The later labs examine failure, reuse, and stale handles. No allocator
packages or external data are needed.

# Draw the invariant before writing code

Our example has capacity 32 in bytes. The arena's cursor is the number of
bytes already reserved. The invariant is that the cursor lies between zero
and 32 inclusive. The half-open interval from zero to the cursor is occupied.
The remaining interval to 32 is available. This is a logical occupancy map.
A byte marked available can still contain data from an older line.

Store a nonempty request of size n only when n is at most the capacity
minus the cursor. This test is equivalent to asking whether the new cursor
would fit, provided the old cursor is known to be in range. Testing with
subtraction first also protects the later addition from overflow in the
native programs. On acceptance, the span starts at the old cursor and ends
at the new cursor. Adjacent allocations may share a boundary, but half-open
intervals share no byte at that boundary. On refusal, the cursor and
the previously stored contents remain untouched.

For five bytes spelling hello and then one byte spelling an exclamation
mark, the spans are from zero up to five and from five up to six. The map
renders the occupied prefix as number signs and the rest as dots. The
terminating zero of a C string is excluded when the caller asks to copy
only five bytes. The Rust code likewise copies the bytes in the slice.
An editor handling UTF-8 may store an encoded string this way, but
byte positions alone need not be character or grapheme boundaries.

```
used=6 free=26
######..........................
reset used=0 free=32
................................
full used=32 free=0
################################
```

# A span is a description, not a lease on the array

An editor stores spans rather than long-lived pointers into the arena.
A span carries a starting offset, a byte count and the current epoch.
Resolution checks that the epoch still agrees and that the complete
nonempty interval is within the occupied prefix. It checks the starting
offset before subtracting it from the cursor. That ordering matters
when the caller supplies an out-of-range offset. This is ordinary bounds
validation. The arena is not a system for authenticating arbitrary
in-range descriptions minted by callers.

C uses one fixed array and copies bytes with memmove. A successful call
to store requires a valid output location and a readable source with at
least n bytes. The demonstration passes separate fixture arrays.
Resolve returns a pointer into arena storage. A caller must stop using it
before reuse changes the bytes and must keep the arena alive while it is
being read. The epoch test protects a later resolution of a span.
It does not retroactively invalidate or revoke a previously obtained
C pointer.

Rust gives resolution an ordinary shared slice borrow tied to the arena.
Mutation requires an exclusive borrow, so safe Rust code cannot keep
reading a previously returned slice across an interleaved reset.
The copied Span value is independent of either kind of borrow. A stale
Span therefore still needs the logical epoch validation when resolved
again. The two languages implement the same arena policy with different
ways of enforcing access to the native storage.

# What reset restores

Reset changes the epoch and sets the cursor to zero. It does not zero the
backing array, allocate a fresh array, or return memory to the operating
system. It restores the capacity visible to this particular allocator.
If the epoch cannot increment without overflowing its 64-bit range,
reset reports failure and preserves the old state. It does not wrap to an
identifier that a long-retained old span might have used.

A 32-byte request fits immediately after a successful reset, exercising
the inclusive capacity boundary. An old five-byte span is still expired
even after those offsets have become occupied again. In contrast, testing
only bounds would correctly reject a span just after the reset and
incorrectly accept it as soon as enough unrelated bytes were stored.
That gives a concrete regression test for the epoch check.

# Why appending does not overlap

The mathematical state records the cursor and epoch. [EditorArena.store](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08U-memory-you-can-account-for/lean/Arena.lean#L17)
implements the integer decision. On a successful result,
[EditorArena.storeSpecification](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08U-memory-you-can-account-for/lean/Arena.lean#L29) establishes four facts. The new cursor
fits, its increment is the requested size, the start is the old cursor,
and the new span is live. The proof separates the accepted and refused
branches. Only the accepted branch can equal a successful result. Its
guard supplies the capacity bound and its returned values make the
start and endpoint equalities immediate.

If an earlier span was live before the call, its exclusive upper
endpoint was at most the old cursor. The new span starts at that cursor,
so the former ends at or before the latter begins. That implication,
under those exact premises, is [EditorArena.earlierDisjoint](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08U-memory-you-can-account-for/lean/Arena.lean#L43). It does not
require the old span to be exactly the preceding allocation.

[EditorArena.restoreCapacity](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08U-memory-you-can-account-for/lean/Arena.lean#L54) proves the successful reset result under
an explicit epoch-headroom hypothesis. [EditorArena.oldSpanExpired](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08U-memory-you-can-account-for/lean/Arena.lean#L58) proves
that a saved span in the former epoch cannot be live in the new one
regardless of the new cursor. It compares epochs directly, not storage
addresses. The corpus compares actual C and Rust contents and traces.
The Lean model proves integer and interval properties. It does not
formalize C pointer provenance, Rust's compiler, or implementation
equivalence on all native executions.

# Work, memory and lifetime limits

Checking space, resolving a span and resetting the cursor use constant
work in the machine-word model. Copying n bytes takes linear work in n.
The arena retains 32 bytes of backing storage plus its metadata, and each
retained span uses fixed metadata. Drawing the complete map takes time
proportional to capacity, not the number of live spans. There is no
per-span reclamation or compaction. A workload keeping one span much
longer than the others cannot exploit this reset policy until that
span's borrower releases it or the editor copies the data elsewhere.

A refusal means that this fixed-size space could not serve that request,
rather than that the process exhausted memory. If this arena were
used for borrowed editor buffers, a scope boundary such as completion
of a line is a sensible place to reset only after outstanding users stop
depending on the old contents. The example measures neither allocator
latency nor resident memory. The capacity is logical and should not
be interpreted as a process footprint.

# Laboratories and worked solutions

## Exercise 1 · Label six occupied bytes

Write the two intervals and draw the occupancy map after storing
hello and an exclamation mark. Find both the remaining capacity and
the offsets at which the bytes can be read.

**Hint.** The left endpoint is included and the right endpoint is not.

**Solution.** The intervals start at zero and five, with exclusive upper
endpoints five and six. Exactly six bytes are occupied and 26 are free.
The fixture reads both resulting spans and checks their contents.
[EditorArena.exerciseMap](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08U-memory-you-can-account-for/lean/Arena.lean#L67) proves the arithmetic and exact transition.
The native arena structs additionally hold the underlying byte arrays.

## Exercise 2 · Distinguish a reset from replacement bytes

Save the first span, reset, then store a single 32-byte piece.
What happens to both the new and old spans? Repeat the reset test
with the epoch already at its maximum.

**Solution.** The first reset restores all 32 bytes of capacity. Once
the entire buffer has been reused, the new span may be resolved,
while the saved span fails its epoch comparison. At the maximum epoch
the reset fails and preserves the old cursor. [EditorArena.exerciseReset](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08U-memory-you-can-account-for/lean/Arena.lean#L71)
and [EditorArena.exerciseReject](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08U-memory-you-can-account-for/lean/Arena.lean#L78) check those abstract cases. The C and Rust
fixtures check the corresponding actual return values.

## Exercise 3 · Try to exceed the available interval

From a cursor of six, request 27 bytes, then request zero bytes.
Explain why a span starting at the largest possible machine offset
must be refused without subtracting it first. Run the bounded sweep
to check every pair of request sizes from zero to 32.

**Solution.** The 27-byte request exceeds the 26 bytes available and
the empty request is outside the contract. The safe range-check first
rejects an offset above the current cursor, so an extreme starting
offset is never used to form a subtraction or pointer. The proof
[EditorArena.rejectOverlarge](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08U-memory-you-can-account-for/lean/Arena.lean#L50) handles every mathematical request that
exceeds space. Both native programs compare 1,089 bounded cases to
the integer acceptance rule, including the exact-fit boundary, and
check that all successful reuses and cursor values match their oracle.

```
bash code/check.sh
cd lean && lake build
```

# A question that can be refuted

Can a fixed arena serve a stream of line-construction events with fewer
external heap allocations, without losing edits that survive the scope
boundary? Compare two implementations while saving the same accepted and
refused request sequence. Vary the distribution of line sizes and the
fraction of spans that survive each line. Count relocation copies and
heap allocations separately. If long-lived spans regularly force
repeated copies whose cost erases the presumed advantage, a fixed arena
alone is unsuitable for that workload. The fixtures in this chapter
establish bounds and correctness observations, not that performance claim.

# References

[WG14 N1570, 2011](https://www.open-std.org/jtc1/sc22/wg14/www/docs/n1570.pdf),
sections 6.5.6 and 7.24.2.2, provides the C pointer and memmove background.
The build records the actual C11 compiler.

[The Rust Programming Language, References and Borrowing](https://doc.rust-lang.org/book/ch04-02-references-and-borrowing.html)
explains why mutating through an exclusive borrow and reading a retained
shared borrow cannot overlap in this safe program. The experiment pins the
compiler release in the workflow and records it with the trace.
