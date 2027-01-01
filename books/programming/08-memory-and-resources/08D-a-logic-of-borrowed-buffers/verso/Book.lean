import VersoManual
open Verso.Genre Manual

#doc (Manual) "A Logic of Borrowed Buffers" =>
%%%
authors := ["AItoBit"]
%%%

# A writer that can begin without disturbing readers

A small image editor has two scratch buffers. A preview job and an
inspection pane both read the first buffer. A worker asks to write it.
That request must wait while the readers hold access. The worker can
instead write a second buffer that represents different storage.
A permission rule that says only one writer may be active anywhere
would reject a useful operation without protecting any additional byte.

The project isolates the meaning of shared and exclusive permissions.
You will specify a small calculus, prove that distinct writers cannot
hold the same buffer, and run compatible and incompatible traces
through a safe Rust interpreter. The prerequisites are finite lists,
logical implications, mutable arrays, and basic familiarity with Rust
enums. The calculus represents explicit release events and a single
owner per write permission. It does not model lifetime inference.

# Name a resource before granting permission

The two buffers each cover eight bytes. Give a byte a physical position
in the model by multiplying the buffer number by eight and adding
the in-buffer offset. Both indices belong to fixed bounds. Thus
the first buffer's positions run from zero through seven and
the second buffer's positions run from eight through fifteen. This
abstraction is about separated storage. Two differently named
slices of the same backing array would not automatically be separate.
An extension for slices must check actual address intervals.

A mode is free, a list of shared readers, or an exclusive writer.
The type does not have a constructor that simultaneously
contains shared readers and a writer. The mode also records
which client received a permission. An exclusive writer may
read its own buffer. Another client cannot read it through that mode.

Each transition names one buffer, one action and one client. From
free, granting a read makes a singleton reader list. Another
reader can join without replacing earlier readers. A client
may not register the same read twice. Otherwise a single release
would be ambiguous. Release removes a registered reader,
restoring the free state when the list empties. A write grant
requires free mode and a write release requires the actual holder.
The native interpreter uses a three-bit reader mask for this finite
example. The proof model uses a list to state membership directly.
Legal transitions never produce an empty reader list.

# Use the permission to check real operations

Reading and writing the byte arrays are separate from grant and
release. A read requires either shared participation or the current
write permission, and its offset must exist. A write requires
the current write permission and an existing offset. A refused call
leaves both permission modes and byte arrays unchanged. Releasing
a write permission does not clear the array, so a later authorized
reader sees the prior write.

The Rust methods take a mutable reference to the bank when they execute
a command. These native Rust references enforce the interpreter's own
memory discipline. The symbolic client identities and explicit release
events are a second layer. No byte-array references escape to the
represented clients. A thread-safe library handing actual references
to clients would require additional design and proof, for example
lifetimes, guards, synchronization, or a linear capability interface.

The fixture stores 11 in the first byte of buffer zero and 22 in the
first byte of buffer one. Two clients acquire reads on buffer zero.
A third client's attempt to write that buffer fails. The same third
client can write 17 into buffer one after acquiring its write
permission. Releasing just one reader is insufficient to free buffer
zero. When both release, a writer takes buffer zero and writes 37.
The two writes are allowed at the same time because their regions
are separate. A subsequent reader sees 37 after the first writer
releases.

# State and prove the relevant invariants

[BorrowedBuffers.onlyOneWriter](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08D-a-logic-of-borrowed-buffers/lean/Permissions.lean#L37) starts from two claims that one mode grants
write permission. Both identify that mode with an exclusive
constructor, so the two constructor applications are equal.
Injectivity forces the holder names to agree. This is a structural
proof. It does not depend on a scheduler, mutex implementation or
random trace distribution. [BorrowedBuffers.foreignReadDenied](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08D-a-logic-of-borrowed-buffers/lean/Permissions.lean#L45) enforces the
matching read restriction under a distinct-client premise, and
[BorrowedBuffers.sharedWriterDenied](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08D-a-logic-of-borrowed-buffers/lean/Permissions.lean#L52) exposes the refusal in every shared mode.

[BorrowedBuffers.otherBufferPreserved](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08D-a-logic-of-borrowed-buffers/lean/Permissions.lean#L60) states a frame property. Updating one
component leaves any distinct component unchanged. Its proof reduces
the conditional in the update at the different index. The Rust
tests compare the other buffer's permissions and bytes on every
accepted event. On rejection they compare the entire bank.

[BorrowedBuffers.separateBytes](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08D-a-logic-of-borrowed-buffers/lean/Permissions.lean#L66) proves that distinct buffer identities with
bounded offsets cannot name one physical position in the specified
representation. If two positions were equal, the difference between
the multiples of eight would be the difference between two offsets
in the range zero to seven. The only multiple of eight in that
difference range is zero, forcing the buffer numbers to match.
This supplies the separation premise needed for concurrent ownership
in the model, without pretending the interpreter itself is concurrent.

The model separates rights from behavior. [BorrowedBuffers.writeValue](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08D-a-logic-of-borrowed-buffers/lean/Permissions.lean#L84) encodes
when a modeled write returns a value under a mode. Native byte-array
updates and the bit-mask implementation are checked by executing
the trace and the finite permission matrix. They are not verified
compiler refinements in Lean. Exhaustiveness applies to three
clients and the documented permission modes, rather than to
arbitrarily many buffers, clients or dynamic trace interleavings.

# Costs and failure modes

For the native three-client model, updating a reader mask, granting a
writer, and reading or setting a byte all take constant work in a
fixed-word machine model. The list model checks membership or removes
a reader with work proportional to the reader list length. The
proofs do not depend on the mask optimization. If the client set
outgrows a word, a mask may need multiple words and a different
bound. Adding timeouts, nested reads or editor cancellation would
also require stating what releases a permission and whether an
abandoned client can prevent progress.

The Rust program compiles both the command trace and a comparison
against an independent Boolean-array description of the permission
matrix. It checks 132 transitions across 11 modes, four commands,
and three clients. The other 21 rows are a concrete execution
with actual mutable buffers. The checked output records both final
sentinel bytes. No timing or fairness property is inferred.

# Laboratories and worked solutions

## Exercise 1 · Count outstanding readers

Two distinct clients request a read, then a third requests a write.
Release the first read only and repeat the write request. At which
point can the writer succeed?

**Hint.** A shared mode counts participants individually.

**Solution.** The first release leaves the second reader. A write
is refused before that release and after it. Once the last reader
releases, the free-to-writer transition succeeds.
[BorrowedBuffers.exerciseSharing](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08D-a-logic-of-borrowed-buffers/lean/Permissions.lean#L75) computes those states. The native trace
contains both refusals and the eventual grant.

## Exercise 2 · Write disjoint bytes and reject a wrong writer

Hold write permission on buffer one for client two. After freeing
buffer zero, grant its write permission to client zero. Try to write
37 into buffer zero first as client two and then as client zero.
Finally try offset eight on buffer one.

**Solution.** The first request is denied because a writer for buffer
one cannot write buffer zero. Client zero successfully writes 37
at the zero offset. Offset eight is outside the legal interval in
buffer one and is denied even for its rightful writer.
[BorrowedBuffers.exerciseWriting](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08D-a-logic-of-borrowed-buffers/lean/Permissions.lean#L87) checks the abstract outcomes. The Rust
interpreter confirms the second buffer still starts with 17.

## Exercise 3 · Protect release and preserve a read after it

Try releasing an exclusive permission using the identity of another
client. Then release with the original identity and let a new
reader inspect the stored value.

**Solution.** A foreign release is an illegal transition, so the
write permission remains active. The original holder can release it.
The new reader then gets a shared permission and observes 37.
[BorrowedBuffers.exerciseRelease](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08D-a-logic-of-borrowed-buffers/lean/Permissions.lean#L94) formalizes the authorization part, and the
code trace checks both the release outcome and the byte read. The
false release is a useful regression because a model that stores
only a Boolean writer flag could not distinguish the two clients.

```
bash code/check.sh
cd lean && lake build
```

# A research question about chosen slices

Can a model of disjoint intervals admit more safe editing schedules
than a coarse model that locks an entire backing array? Define two
small interpreters using the same offset trace and compare how many
requests are refused. Use an exhaustive small address space to check
that every simultaneous write agrees with separation. A single overlapping
write admitted by the interval checker falsifies the safety claim.
Equal refusal rates on workloads containing many disjoint subranges
would undermine the expected benefit. The changed model would need
separate evidence for blocked clients and progress, in addition to
the permission proof.

# References

[The Rust Reference, Borrow Operators](https://doc.rust-lang.org/reference/expressions/operator-expr.html#borrow-operators)
describes shared and mutable references. The executable uses safe Rust
and a separately defined permission machine for its logical clients.

J. C. Reynolds, [Separation Logic: A Logic for Shared Mutable Data Structures](https://www.cs.cmu.edu/~jcr/seplogic.pdf),
LICS 2002. This chapter uses a small direct frame and disjoint-address
argument, rather than implementing the paper's full program logic.
