import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can Hot Reload Preserve Object State?" =>
%%%
authors := ["AItoBit"]
%%%

# The pending edit is part of the live state

An editor keeps a small list of notes. A sidebar holds a reference to one
of them. A pending edit for that note has not been applied to the document
yet. The next version replaces a single label field with a title and a
subtitle. The document on disk is easy to convert, but the next redraw
depends on the sidebar reference and the pending edit as well.

A replacement object with the same identifier can look correct in a
saved document and still leave the sidebar showing an obsolete note. An
upgrade can also preserve the note and silently drop the unapplied edit.
We will test a narrower claim that is implementable in a small in-process
editor. An update at a quiescent boundary can change the representation
of both payloads, retain the objects that carry them, and preserve or
reject edits according to the same revision policy.

You should know references, dictionaries, and the difference between
mutable state and an immutable value. Dart and GNU Smalltalk implement
the same protocol. Lean 4 checks the abstract state transformation.
The prototype migrates application state through stable handles.
VM-level code replacement, distributed transactions and filesystem
durability require separate mechanisms.

# Declare identity, revision and representation

A live note combines a stable identifier, a monotonically increasing
revision number, and a payload. A queued edit carries the target
identifier, the revision it read, and a replacement payload. Changes to
the schema do not themselves change the logical content or revision.
An ordinary applied edit changes content and advances the note's
revision once.

A schema-1 payload is one raw string containing exactly one separator,
the vertical bar, and a nonempty piece on each side. Thus
`menu|blue` can be split into the title `menu` and subtitle `blue`.
A second bar or a missing field makes the migration ambiguous under
this grammar. The program preserves each field exactly and does not
guess that a second bar was intended as punctuation. A broader grammar
could have an escaping policy, but changing that policy would require
a versioned codec.

Schema 2 stores a structured pair. It can render the legacy string
back for observation. Native Dart checks references with `identical`.
The Smalltalk fixture uses identity comparison `==`. Both checks are
stronger than equality of note keys. The Lean model represents the
keys and revisions that a client observes. The distinction between
abstract metadata and physical identity remains explicit throughout
the experiment.

# Separate staging from commit

At the start, create two empty staging collections. Visit each note,
decode its label, and pair the resulting structured fields with the
existing note handle. If any note is invalid, discard the plan and
return that error before writing to a live object.

Next validate the queue. Look up each target by identifier. Require its
current revision to equal the base revision recorded by the edit.
The protocol admits at most one pending edit per note in a batch.
Reject duplicate targets because this example defines no rebase or
merge semantics. Convert the pending label using the same codec as
the note. At this stage only newly allocated payload values and
planning collections have changed.

When both plans are complete, assign the converted payloads to their
original handles and then set the editor schema to version 2.
The code uses plain in-process operations, with no client callback
between these assignments. A later call to reload returns an already
migrated result and changes nothing. A successful migration leaves
a pending edit pending. The explicit apply command is what consumes it.

An apply validates the whole queue again. A different committed edit
might have arrived between reload and apply, making the recorded base
revision stale. Check also that the revision can still advance. In the
lab the maximum is 2,147,483,647, an explicit protocol limit shared
by both runtimes. Only after all checks pass does the editor replace the
committed payloads, increment their revisions and consume the batch.
This two-phase structure prevents an earlier valid edit from being
applied just before a later stale edit is discovered.

# Follow both representations through a worked session

Start with note n1 at revision 4 and its committed label
`menu|blue`. Queue a change to `menu|green` with base revision 4.
The second displayed note stays unchanged. After reload, both the
note and its pending edit still occupy their previous handle locations.
Their label representations are structured, the sidebar observes
the same note, and n1 still carries revision 4. An isolated comparison
constructs a different object with the same key and payload.
Both runtimes confirm that the replacement loses reference identity.

The first apply commits `menu|green` and advances n1 to revision 5.
A subsequent ordinary edit to `menu|amber` uses the version-2 queue and
moves the same note to revision 6. These transitions check that the
migration leaves a usable editor. A hand-written transcript supplies
the expected states for all three execution modes.

Now try a batch with two independent edits. After reload, change
the second target's committed content and advance its revision before
attempting to apply the batch. The pending edit on the first target
is still valid. The one on the second target is stale. The whole
apply is rejected. Both note payloads, their revisions, the schema
and the pending sequence remain as they were immediately before
the failed apply. The snapshot comparison covers both committed
and pending records and distinguishes schema-1 from schema-2 fields.

# The proofs and their hypotheses

In [`EditorMigration.decode`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L10), the lexer boundary is an already split
list of text components. Exactly two nonempty parts with no separator
inside them are admissible. Under those hypotheses,
[`EditorMigration.decodeTokens`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L16) states that decoding the two components
from a valid pair returns it. The Dart and Smalltalk code also checks
the raw string boundary. The proof does not prove equivalence of
their string libraries or Unicode processing.

[`EditorMigration.upgradeMetadata`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L36) applies when an individual conversion
succeeds. It returns the same key and revision with a new payload.
The empty sequence carries no metadata. In the nonempty case,
successful conversion means the head converts and its entire tail
converts. Applying the single-entry guarantee and the induction
hypothesis proves [`EditorMigration.upgradeSequenceMetadata`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L53).
For a successful reload of a world,
[`EditorMigration.reloadPreservesMetadata`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L112) applies the sequence
theorem to both committed notes and queued edits. In particular it
preserves the order of pending edits.

Applicability depends on identifier, revision, duplicate policy and
the revision bound. It does not read the label itself.
[`EditorMigration.applicabilityPreserved`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L130) formalizes the result after a
successful overload of representation. The proof rewrites both
metadata lists by their equalities. It holds for the read-only
reload validation as well as for validation that checks whether a
revision can advance. An external edit between the operations can
invalidate the unchanged-state hypothesis, so apply repeats validation.

[`EditorMigration.applyUpgradeCommute`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L139) concerns a single eligible
note and edit whose payloads both decode. The chosen new content is
the edit's payload in both orders, and incrementing the note's
revision commutes with changing its representation. The theorem
does not admit a stale edit, because eligibility belongs to the
separate batch-validation step. In the mathematical state transition,
a rejection returns no candidate world.
[`EditorMigration.rejectedState`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L168) proves that the retained world then
equals the prior world. The native tests check that the implementations
really preserve their observable state on those error paths.

# Costs and uncertainty

Let N be the number of notes, E the number of queued edits, and B the
number of characters in their input labels. The native implementations
scan the labels and look up targets through hash maps. Assuming ordinary
hash behavior and bounded key lengths, planning takes expected
O(N + E + B) work and keeps O(N + E + B) additional storage. The commit
writes N plus E payload references without growing the notes table.
The apply phase visits the edit queue twice, once to validate and
once to commit. These are costs of the source algorithms. The proof
model uses finite lists rather than hash maps, so this is not a
claim about compiled Lean performance.

These observations cover deterministic success and rejection fixtures
under single-process, quiescent operation. They do not estimate
latency, the probability of a version conflict in real use, or
behavior under out-of-memory exceptions during allocation. A different
execution model would need reader synchronization or an atomic root
swap, and recovery after a crash would need durable ordering or
logging. Even an atomic root swap preserves client references only
if readers use an indirection or explicitly refresh stale aliases.

# Laboratories with solutions

## Exercise 1 · Compare two objects with one key

Make the same-key replacement from the worked session. Predict both
key equality and reference equality. Then retain the original handle
while upgrading its payload.

**Hint.** A key identifies a record in the application. A handle also
has an allocation identity.

**Solution.** Equal keys do not imply that the objects share an
allocation. The comparison constructs a distinct handle with key n1
and observes unequal references in Dart and Smalltalk. Updating the
old handle's fields instead preserves every reference to that handle.
[`EditorMigration.exerciseReplacement`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L201) gives a mathematical witness
with equal keys and distinct allocation labels. The native programs
directly check identity in each runtime, which is stronger evidence
than comparing the abstract labels alone.

## Exercise 2 · Preserve an unapplied edit across the field split

Work through the two-stage migration with n1 at revision 4, then apply
the queued `menu|green` edit. Which state changes belong to each step?
Try a second reload and a newly queued schema-2 edit.

**Solution.** Reload changes both payload representations but keeps the
note, edit, base revision and pending order. The second reload is a no-op.
Apply installs the green label and advances to revision 5. The next edit
to `menu|amber` works at revision 5 and advances to 6. The exact core
trace is [`EditorMigration.exerciseSuccessful`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L176). The expanded native
trace verifies both the successful application and operation after reload.

## Exercise 3 · Make a whole batch fail without losing its drafts

Try an ambiguous committed label, a missing draft field, and an edit
whose target revision has moved since reload. Include one independent
valid edit ahead of the stale edit. What evidence shows that writing
did not start prematurely?

**Solution.** Ambiguous values are rejected during planning. A stale base
revision is rejected before apply writes any note. Snapshot equality before
and after each failed batch includes the independently valid note,
every pending edit, their representations and the schema. The separate
negative fixtures also reject a missing target, duplicate target, and
revision exhaustion. See [`EditorMigration.exerciseAmbiguous`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L180),
[`EditorMigration.exerciseConflicts`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L189), and [`EditorMigration.rejectedState`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07F-can-hot-reload-preserve-object-state/lean/Migration.lean#L168).
The runner compares all receipts with the fixed CSV and checks identity
and rollback internally in each required language.

```
bash code/check.sh
cd lean && lake build
```

# Evidence and a question about concurrent readers

The tested programs used Dart 3.14.5 and GNU Smalltalk 3.2.5 on Linux
x86-64. Dart's JIT and AOT executable and the Smalltalk VM agreed on
11 receipts, including seven unchanged rejection states. The independent
negative identity example reuses a key but changes the object. Five
extra malformed labels check missing, empty, and repeated separators.
The archived logs and hashes show which tooling actually ran. Lean 4.19.0
compiled and audited the separate model. There is no verified
refinement between either VM and that model.

A follow-up could test whether a short quiescent boundary is enough
when readers asynchronously retain a reference spanning multiple
notes. Compare the current per-handle publication with a versioned
root object that provides consistent snapshots. Allow yields only
at predeclared points, enumerate short interleavings, and record
which schema version each read sees. An observation combining old and
new representations in one logical read falsifies atomic publication
for that design. If mixed reads only occur for clients that broke
the stated reader protocol, the next question is whether that
protocol is usable under realistic editor callbacks.

# References

M. Hicks and S. Nettles, [Dynamic Software Updating](https://www.cs.umd.edu/~mwh/papers/dyn_update.pdf),
ACM Transactions on Programming Languages and Systems 27(6), 2005.
The paper includes runtime code and data transitions. This chapter
tests the narrower application-level state transformation.

[Flutter hot reload](https://docs.flutter.dev/tools/hot-reload) explains
how its development tool combines new code with previous state. The
chapter's experiment selects a subset of that general problem.
[Dart's identical](https://api.dart.dev/dart-core/identical.html)
specifies reference identity. The [Dart SDK archive](https://dart.dev/get-dart/archive)
documents the versioned release mechanism.

[GNU Smalltalk User's Guide, Chapter 1](https://www.gnu.org/software/smalltalk/manual/gst.pdf#page=7)
describes file execution and image selection. The experiment used its
3.2.5 native runtime and the distribution image.
