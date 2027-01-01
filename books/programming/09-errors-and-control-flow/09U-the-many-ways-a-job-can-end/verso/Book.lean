import VersoManual
open Verso.Genre Manual
#doc (Manual) "The Many Ways a Job Can End" =>
%%%
authors := ["AItoBit"]
%%%

# A report that cannot be half replaced

A daily job converts a column of small numbers into a report.
The previous report is still useful while the new one runs.
A user cancels after the first new row, or a malformed record
arrives late. In either case the job has already done real work.
If it wrote directly into the public file, the old report has
already been damaged. How can the user stop work without
publishing the partial result?

You will build a Go program and a Kotlin/JVM program with
the same observable contract. You need basic file I/O,
functions that return errors or throw exceptions, and a Linux
shell. You will distinguish closing a handle from removing a
file, and use a small Lean model to see which parts of the
argument depend on the filesystem.

# Define the observable result

The input is a regular file of at most one mebibyte in the
laboratory. Each record consists of one to six ASCII digits.
Accept LF and CRLF endings and a last record without a newline.
An empty input produces an empty report. Leading zeroes are
legal. Convert each record to its decimal value, double it and
write a canonical decimal line. The largest output value is 1999998.
A single malformed line fails the whole import and
reports the one-based row number. A final blank record is
invalid. Do not use a text I/O default to decide which inputs
belong to the protocol.

For the sequence seven, zero-three and 999999, expect lines
14, 6 and 1999998. The test fixture uses a mixture of endings.
The Kotlin byte reader retains enough characters to reject a
long digit record while consuming it without storing arbitrary
lengths. The Go scanner reads at most the declared input
budget. A private course directory excludes concurrent
replacement of the input while it is being processed.
The programs do not treat a size check as protection against
an independently changing file.

Before a successful commit, the prior destination must still
be visible. If no destination existed, no output appears.
An error must close any live file handles and remove temporary
output when the filesystem permits deletion. A successful call
installs exactly the complete transformation. The input text
must survive both paths. In this lab the destinations are
ordinary files on a Linux provider supporting same-directory
atomic rename.

# Keep provisional ownership separate

Open the input for reading. Create a unique temporary sibling
of the destination. This places both names on the same
filesystem and prevents independent invocations from choosing
the same temporary filename. Parse and write only to the sibling.
Check the result of closing the output to catch errors reported
by the writer. Close the input. A final cancellation poll
comes immediately before the rename. Rename replaces the
public name in one namespace operation on the tested provider.

That operation is the commit point. Prior to it, visible output
is old and the implementation owns the staging file. After
success, the new file belongs to the destination and the staging
name has disappeared. If cancellation is first observed before
commit, clean up and return a cancellation error. If a cancel
request arrives after the last poll or during rename, a
successful rename wins. An asynchronous request cannot make
the check and rename a single atomic instruction.

Go binds resource lifetimes with deferred closes and removal.
The original operation error takes precedence over deferred
cleanup in this implementation. The test suite verifies normal
filesystem cleanup, but an I/O failure during cleanup can leave
a temporary file. Kotlin installs nested close scopes through
`use` and removes the staging file in a final clause. If
deletion fails after another exception, it is attached to the
primary failure. This makes the failure observable to an
embedding application. Short of a separate recovery policy,
neither language can guarantee successful deletion after the
underlying filesystem refuses to perform the operation.

Closing a handle does not delete its name. Deleting a name does
not necessarily close another live reference. A test that merely
lists the directory could pass even while an importer leaks the
descriptor of an unlinked temporary file. The in-process tests
check both the names and the targets of open descriptors under
the fixture's directory. The prefix also matches a procfs
target marked as deleted.

# Give cancellation a precise contract

The Go entry point converts an interrupt into context
cancellation. Kotlin passes an atomic flag into the import
function. An embedding process can set it concurrently. The
Kotlin CLI's optional phase repeatedly reproduces the desired
poll boundary. Abrupt JVM termination is outside this
cooperative interface. Neither program interrupts a blocked
filesystem syscall through the flag. Cancellation latency
includes time to the next poll, potentially an entire blocking
operation. Do not promise a maximum latency without a bound
on that operation.

Poll at entry, after input acquisition, after temporary creation,
after each write, after both handles are closed, and just
before rename. The staged and write boundaries exercise
different program points even though they have the same
abstract ownership state. Cancellation at sealed still needs
to remove the staging name. Cancel after a first successful
write to see that output was actually produced before being
discarded.

If the second row is an invalid numeral, the first write can
succeed. The parser returns the row number, but the public file
remains old. Prove this in prose by tracking the one operation
that can modify the destination. Neither scanner nor writer has
an output handle for the public name. The only modification
occurs after successful validation, closure and the final poll.
The failed path bypasses that operation and unwinds the owned
resources.

For N bytes of valid input, parse and write work is linear in
N in both implementations, with no replay of accepted rows.
The staging file takes space proportional to the output. Go's
scanner may allocate up to its fixed token budget on a malformed
long line. Kotlin's byte reader bounds its record buffer, and
the filesystem reads through a buffered stream. The bound does
not account for waiting on the operating system. This chapter
does not infer crash durability from namespace atomicity.
A power failure can require file and directory synchronization
and a recovery protocol beyond the exercise.

# Run the failure matrix

```
bash code/check.sh
(cd lean && lake build)
```

Each runtime runs an in-process test for all six boundaries.
For every case compare the input with its original bytes, the
destination with the preexisting value, and the directory with
the two supported names. Inspect the same process's descriptor
list before exit. Test empty input, mixed line endings and an
input without a terminal newline. Four negative records cover
a leading plus, a bare interior carriage return, an overlong
digit sequence, and a blank second row. The thin command-line
wrappers are compiled separately and their outputs compared
with the shared fixture.

These tests observe the documented filesystem and chosen
injections. A falsifiable follow-up inserts an instrumented
fault between the final poll and rename, with an independent
observer opening the destination repeatedly. The question is
whether any reader sees a prefix. One observation of a prefix
would invalidate the namespace claim for that provider and
test. Reproduce across supported filesystems and separate
observer failures from import errors. Forced process deaths
require a separate experimental protocol.

# Lean model and its boundary

The abstract state has two resource bits, a staging bit and
the visible output. `before` maps each phase to that state
assuming the preceding steps succeeded. `unwind` clears
the three ownership bits while preserving visible bytes.
`earlyExit` proves the cleanup result for each of the six
abstract phases. `cleanupIdempotent` allows a second cleanup
to leave the state unchanged. `writesCannotCommit` requires
the modeled write state with open resources, while
`sealedCanCommit` establishes publication in the sealed state.
A real close or deletion can fail and the kernel calculus
does not model that syscall. The executable observations
test that the native scopes implement this behavior on the
fixture filesystem.

# Exercises

## Stop after the first write

Predict the state of the input, staging name, destination and
descriptors before and after cancellation at write.
Use the cancellation phase to test both languages.

## Introduce a second-row failure

After writing the decoded first row from 1, add an invalid
second row consisting of a plus sign and one digit.
Predict which message is returned and what the old file contains.

## Publish a complete result

Run all three valid numbers without canceling. Compute the
result by hand and show why the published record count equals
the valid input count. Explain whether the old destination
must remain visible after a successful rename.

# Solutions

With cancellation at write, both handles and the temporary
name exist before unwind. After a successful cleanup both
handles close and the temporary name disappears. The old
report is unchanged. Formalize the abstract state at this
checkpoint using `exerciseCancelWrite`. The native test
iterates over phases and checks the result before the process
exits, so the result cannot be explained by the operating
system closing leaked handles on exit.

The second-row failure reports line two and the accepted
ASCII format. The temporary report may contain 2 and a
newline, but the destination must still show the old bytes.
`exerciseMalformedSecond` formalizes unpublishable write
state and its preserved output. The Go and Kotlin test
routines reproduce the message, unchanged output and cleanup.

A successful run publishes 14, 6 and 1999998 with newline
terminators. `doublingPreservesLength` follows because map
applies one function to each list element. `exercisePublish`
computes the specific output and modeled ownership state.
A reader opening the new path after the rename observes the
new report. A reader with a descriptor opened earlier can
continue reading the previous file on Linux. Both CLI
implementations are checked against the same full result.

# References

The [Go context documentation](https://pkg.go.dev/context)
defines cancellation signaling. The [Go os package](https://pkg.go.dev/os#Rename)
describes rename and its portability limits.
The [Kotlin use API](https://kotlinlang.org/api/core/kotlin-stdlib/kotlin.io/use.html)
describes resource closure on exception. The [Java SE 21 Files API](https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/nio/file/Files.html)
describes atomic moves and provider constraints. The Linux
[rename manual](https://www.man7.org/linux/man-pages/man2/rename.2.html)
states namespace replacement behavior for the lab environment.
