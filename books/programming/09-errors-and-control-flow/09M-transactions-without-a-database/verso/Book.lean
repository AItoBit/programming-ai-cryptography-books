import VersoManual
open Verso.Genre Manual
#doc (Manual) "Transactions Without a Database" =>
%%%
authors := ["AItoBit"]
%%%

# Three photos halfway through a move

You need to rename three generated files before passing them
to another program. The first move succeeds. The process exits
before the second. A script that blindly starts again tries to
move a source that no longer exists. A script that treats
missing sources as harmless can skip a file that was lost.
The intermediate state has evidence, but it needs a
record of the original intent to mean anything.

You will build replayable batch renames in Rust and C# in a
private Linux directory. You need path handling, command-line
programs, and a basic understanding of a rename operation.
A small Lean library proves the replay argument on a model of
pair states. The complete exercise uses fresh child processes
and checks filenames and contents.

# State the transaction's actual promise

A plan lists source and destination basenames, one comma
separated pair per line. Names have a short ASCII alphabet,
start with a letter or digit, and are distinct across all
source and target positions. A valid plan contains between
one and 128 pairs. Initially every source exists as an
ordinary file and every target is absent. This design excludes
cycles and shifts whose targets are themselves sources.
A two-way swap would need another protocol, such as staging
each file under an independent name.

The directory belongs to the experiment. No other process
writes its names or changes the file types. It is on one
filesystem. Neither command is an adversarial filesystem
sandbox. Rust checks regular-file metadata and disallows
symlinks; C# checks the directory and reparse-point attributes
on the ordinary files in scope. Never point the exercise at a
shared directory with untrusted path changes or special files.

After successful recovery, each target exists with the original
source bytes and no source name remains. The visibility of a
whole batch is not atomic. A reader can observe an intermediate
prefix. Atomicity in the model belongs to one same-directory
rename. The journal provides convergence after a restart.
An unrelated observer does not automatically know whether
it arrived while the directory was halfway through the batch.

# Commit intent before renaming the first file

First parse the plan and check every pair. The preflight
rejects an existing target, a missing source, and invalid or
reused names before starting a batch. Write the unchanged plan
to a newly created staging journal and ask the file to flush
its data. Rename that file to the stable journal name. Only
then begin the data-file operations. Do not derive a new plan
from the files that happen to remain after interruption.

In Rust the staging handle is scoped and `sync_all` asks
the operating system to synchronize its content and metadata.
C# uses a file stream in a scope and calls its flush overload
with disk flushing requested. The programs do not synchronize
parent-directory metadata for every mutation. Those flushes
are therefore an improvement in file handling, not a proof
that the journal survives a power failure. The lab simulates
process exits at documented boundaries on a live filesystem.

A failure before the stable journal is published changes no
data filenames. The tool refuses to treat an orphan staging
file as valid intent. Inspecting it is a distinct decision
because interruption while writing it can leave an incomplete
plan. The experiment checks that the orphan branch fails
without changing the tree.

# Interpret the two names after restart

For each pair, observe whether each of its names exists. When
only the source exists, the move has not happened. When only
the target exists, a rename already happened under the
single-writer and atomic-rename hypotheses. If both names
exist, an unexpected writer or a violated assumption has
introduced a conflict. If neither exists, bytes may be lost.
Both latter states are refused. The tool preflights the
entire plan before taking any action on a resume.

Apply the pending renames in plan order. A successful move
turns source-only into target-only. It cannot change the facts
for any other pair because the names are disjoint. At a
controlled stop, the journal remains. A new process can
therefore repeat the same reasoning. When all pairs are
target-only, remove the journal. Replaying a completed prefix
is safe because the target-only cases perform no mutation.
With no journal and no orphan, a subsequent resume is a no-op.

Let a plan contain K pairs. The initial validation and each
resume inspect a number of names proportional to K. A completed
run issues at most K data renames. Computation stores the
whole bounded plan and an action vector with linear space.
No file payload is copied by these same-directory operations.
Metadata cost depends on the filesystem and cannot be inferred
from the number of pairs alone.

# Check filenames and bytes across processes

```
bash code/check.sh
(cd lean && lake build)
```

The commands use the three-pair fixture in `data/plan.csv`.
Before running either implementation, the Python driver makes
three distinct byte strings and computes the desired final
tree by renaming dictionary keys. For every stop position from
zero through three, it runs a child process and requires exit 75.
It compares the tree immediately after the departure,
including the journal bytes. Resume in a fresh process and
compare again with the independent final tree. Resume once
more and verify the result again. The test also compares a
normal run without injected interruption.

Seven negative controls exercise conflict at start, a missing
source, a reused name, an invalid relative name, an orphan
staging journal, a conflict during replay, and a stop beyond
the end. Each control checks a nonzero exit status, a message,
and identical pre-error and post-error trees. A software
exception and a machine failure are distinct experimental
conditions. This result covers the fixture filesystem and
the controlled exits, with no crash-consistency timing claim.

# Follow the proof into the experiment

`advance` models an accepted pair. Its only resulting state
is target-only, as `advanceForm` shows. A list of targets
replays to itself under `replayTarget`. A list of sources
finishes as targets under `recoverSources`. The proof for a
partly completed prefix removes the first target, applies the
induction hypothesis to the rest, then puts back that target.
`recoverPrefix` states the whole argument for any counts
of completed and pending pairs. `rejectConflict` exposes
the failure rule.

The Lean model abstracts existence and the ordering of states.
It does not prove syscall atomicity, preservation of file
contents, descriptor liveness, or that the platform names a
single physical file. Pairwise disjoint names and exclusive
operation are premises used in the prose correspondence.
The independent tree oracle checks bytes on Linux. Replacing
the model's move with the actual runtime call requires these
conditions and a reliable filesystem.

# Exercises and checked solutions

## Resume after the first rename

Start the three-pair plan and stop after moving the first
file. Predict all names while interrupted. Then resume and
list which pairs cause a rename.

The states are target, source, source. Expect the first
destination, the second and third original sources, and the
published journal. Resume moves only the last two pairs.
`exerciseAfterFirst` calculates the output states. The
prefix test checks both intermediate and complete trees in
Rust and C# with the shared oracle.

## Replay the complete batch

Arrange a stop after the third move but before journal
removal. Explain how retrying avoids attempting the old names.
How does that retry differ from another resume after the
journal goes away?

All entries already have targets, so no file-move operation
is needed. The first resume removes the journal. A second
resume finds no journal and returns success. Lean's
`exerciseRetryComplete` handles the target-only list.
The final stop in the native test covers both resumes.

## Reject a conflicting recovery

Stop after the first move and create the second target while
keeping its source. Predict what happens to the third source.
Think about the outcome if the tool applied valid moves before
checking the entire plan.

The second pair is both. A full preflight therefore refuses
the plan before mutating the third source, preserving the
evidence and the journal. `exerciseRejectConflict` checks
the abstract decision. The native conflict fixture creates
the extra file and proves that the whole before-and-after
tree, including that file, is unchanged by the refusal.

# What would change the design?

A participant might propose storing a count of completed moves
in the journal. Test whether this improves restart time
without introducing ambiguity between the filesystem and
the count. Inject a failure after each data rename and on both
sides of every progress write, examine actual file identity
and compare with a filesystem-state reference. A single prefix
where progress and reality disagree disproves a recovery
rule that trusts the count without corroboration. A further
experiment with power loss needs a crash model, explicit file
and directory synchronization, and a controlled device.
The process-exit fixture cannot settle that question.

The [Linux rename manual](https://www.man7.org/linux/man-pages/man2/rename.2.html)
documents atomic name replacement on the same mounted filesystem.
The [Rust rename API](https://doc.rust-lang.org/std/fs/fn.rename.html)
and [.NET 10 File.Move reference](https://learn.microsoft.com/en-us/dotnet/api/system.io.file.move?view=net-10.0)
describe the library interfaces and cross-volume limits.
The [.NET 10 FileStream.Flush reference](https://learn.microsoft.com/en-us/dotnet/api/system.io.filestream.flush?view=net-10.0)
documents its flushing overloads.
