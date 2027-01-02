import VersoManual
open Verso.Genre Manual

#doc (Manual) "An Open Source Project From Day One" =>
%%%
authors := ["AItoBit"]
%%%

# Start with the reader's checkout

Suppose a volunteer downloads a utility that a research group uses to allocate small jobs. Its examples work on a maintainer's laptop, but a clean checkout has no instructions. The maintainer accepts a change over chat, copies the new file into a zip, and sends it on. Neither person can tell the next contributor which source revision the archive represents. A first release should give a reader a way to inspect the code, try an example, propose a change, and verify the result without knowing the maintainer's personal setup.

This book teaches that workflow using FairShare, a tiny Python library that divides identical tasks among a fixed number of seats. You will create an isolated Git project, work through an ordinary contribution in a clean clone, review the change from a different checkout, and package a release from the accepted Git tree. Markdown is part of the artifact. The examples and links in the documents are checked by the same rehearsal that checks the code. The required tools are Git and Python. Basic shell navigation, integer division, and the ability to read a short Python function are sufficient.

# Specify the library before the release

FairShare takes a nonnegative integer total and a positive number of seats. It returns one integer count for each seat, indexed from zero. Divide the total by the seat count. The quotient gives a guaranteed base share, and the remainder gives the number of leftover tasks. Add one task to each of the first remainder seats.

For eleven tasks and four seats the quotient is two and the remainder is three. The result is three, three, three, two. Two tasks and four seats gives one, one, zero, zero. With zero tasks the result has one zero per seat. Zero seats does not define a distribution. The public API rejects zero seats, negative arguments, fractional arguments, and booleans. Python's Boolean values behave numerically like zero and one, so explicitly checking the type avoids surprising callers who mistakenly use a flag as a count.

Every count is the quotient or one above it. Their sum is seats times quotient plus the remainder. The upper bound on the remainder ensures there are enough distinct seats for those extra units. Running time and result storage are linear in the number of seats, with integer arithmetic costs depending on the size of the input integers. Adding a CLI does not give the library permission to approximate a large integer or return a partially filled vector.

## Add a feature without breaking the default

A volunteer notices that the early seats always get the leftovers. Add an optional offset letting the next batch start its extra allocation at a different seat. With total eleven, four seats, and offset three, extra units go to seats three, zero, and one. The result is three, three, two, three. Offsets three and seven produce the same result. An offset of zero remains the default. This is a rotation of existing counts, so it preserves the total and the one-task bound on spread. A negative offset is rejected by the public contract.

For each seat, subtract the offset and take the nonnegative remainder modulo the seat count. Python's remainder with positive divisor yields an index between zero and seats minus one. The shifted index is a permutation, with inverse given by adding the offset modulo the seat count. There are therefore exactly as many extra units after the contribution as before it. For an implementation in naturals, add one full seat count before subtracting the reduced offset, so truncating subtraction cannot alter the result.

# Build a contribution trail

The first project version lives under [the initial source tree](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/code/project/fairshare.py). The [README](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/code/project/README.md) gives a visible example, and the [contribution guide](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/code/project/CONTRIBUTING.md) tells a new contributor how to check the untouched project and what reviewers expect. The original teaching project carries an MIT copyright and permission notice. The source archive and executable archive carry that notice. A release operator must account for any other files they add. The REUSE specification describes how projects can associate standardized license identifiers and notices with individual files when a more granular inventory is needed. This example does not run a REUSE conformance check.

Run the [rehearsal](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/code/check.sh) with `bash code/check.sh`. It initializes a disposable repository with a main branch and a tagged first release. Git copies the committed tree to a separate contributor directory using a regular clone. The contributor checks the baseline tests before applying the [worked feature](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/code/solution/fairshare.py). The [updated README](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/code/solution/README.md) documents the new option alongside the old example. Tests exercise the old API, wrap at the last seat, and reject invalid arguments. The change lives on a distinct branch. The lab commits it and checks that the worktree is clean.

For the review simulation, the maintainer starts from a second clone of the upstream project. Git fetches the contribution branch, then accepts it with a fast-forward only. If main had diverged, the merge would stop and leave the two histories available for a distinct review decision. The shell transcript is an example of how to distinguish initial code and an accepted contribution. It does not require credentials or publish a remote issue or PR. Git author and committer metadata in the exercise identifies a dummy teaching persona.

## Package exactly one accepted revision

The rehearsal exports the accepted tag with Git archive. It builds a standard Python zip application from the exported source, notices and documentation. Only the specified release files are copied into the archive input. Unit tests and transient worktree files remain outside the executable distribution. The documented example runs against the packaged archive from a directory outside the repository using Python's isolated mode. A second check imports the module from the archive through an explicit search path. A negative case checks that the packaged command rejects a negative offset. The package is an executable zip application for Python and a source tree, with no package-index upload or wheel dependency.

For source review, inspect the [release tree record](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/data/release-tree.txt) and [Git history](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/data/history.txt) from the executed rehearsal. The executable archive's checksum is recorded with this edition. A hash identifies archive bytes rather than imposing reproducibility across file systems or Python versions. File order, timestamps and metadata can all affect archive bytes. The rehearsal normalizes file modification timestamps, and the checksum provides a check for one build. A stronger experiment would build on different file systems and versions, list ZIP metadata before comparison, and identify the first field that differs.

# Reproduce the checks and interpret the evidence

Run `bash code/check.sh` from the volume directory, or inspect [the executed log](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/evidence/runtime.log). Git makes the revisions and the fresh checkouts. Python 3.12 is sufficient for the standard-library code, and no third-party Python modules are installed. `python3 -B -m unittest discover -v` runs the library tests from either sample project tree. The Markdown checker reads only a small documented form of example and local link. It executes each archived example in the directory it documents and verifies each referenced local file. It is a project-specific test and does not implement CommonMark.

The baseline property test visits eighty totals and fourteen seat counts. The feature test explores offsets below twice the seat count for forty totals and eleven seat counts. These are bounded implementation checks. They help catch off-by-one errors and regressions in conventions. They do not prove arbitrary-size behavior, archive safety in unrelated tools, or integration in production.

In the [Lean model](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/lean/FairShare.lean), `split_total` states the quotient-and-remainder identity over natural numbers. The argument behind the conservation proof is to count one additional unit per rank below the remainder. `bucket_bounds` proves the two possible bounds and `spread` uses them to bound the difference between any two buckets in one direction. Symmetry gives the other direction. `periodic` proves that an offset plus one complete cycle uses the same reduced offset. `length_ok` uses the length of the finite range and the fact that mapping preserves list length. The fixture theorems evaluate the released examples. The permutation proof is in prose. The Lean source models natural inputs, and runtime checks cover rejection of invalid Python arguments. The Git and archive checks are executed separately from the kernel proofs.

# Exercises and worked solutions

## Attempt the release sequence

Exercise one. Calculate the allocation of eleven tasks and four seats and the allocation of two tasks and four seats. State why rejecting a zero seat count makes sense. Run the baseline example and show that the Markdown agrees with the code.

Exercise two. Implement an offset of three for the first case. Show that adding four to the offset changes no allocation. Write a compatible command that defaults to zero offset when the option is absent.

Exercise three. Prove that the packaged release comes from the accepted tag in the lab. Locate the changed commit, and explain why explicitly checking an import from the archive outside the checkout matters.

## Exercise one solution

Eleven gives a quotient of two and remainder three, and two gives a quotient of zero and remainder two. Place the extras at lower indices. Use the tests in [the baseline project](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/code/project/test_fairshare.py), the first Markdown example, and the baseline Git tag to check the result. A positive seat count supplies the divisor and a nonempty set of possible recipients for positive totals. `initial_example`, `sparse_example`, and `empty_work_example` verify the natural-number examples.

## Exercise two solution

Assign the extras beginning at seat three and wrap to zero, so seat two receives only the quotient. Offset seven has the same remainder modulo four. The [runnable feature tests](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23U-an-open-source-project-from-day-one/code/solution/test_offset.py) and the updated Markdown verify both the wraparound output and the compatible default. `rotated_example` and `periodic` certify the concrete and general offset calculations.

## Exercise three solution

Resolve v1.1.0 in the independent maintainer clone. The rehearsal asserts exactly one accepted commit since v1.0.0, and Git archive exports from the tag. Inspect the recorded history and tree. In a clean directory the CLI and a separately directed import both exercise the archive. Without this step, the interpreter can load the source checkout in preference to an incomplete package. `length_ok` and the concrete allocation theorem model the packaged example's result. Git's revision identities and the package file checks are runtime evidence, outside the Lean arithmetic model.

# Sources and a reproducibility question

Consult the Git [archive manual](https://git-scm.com/docs/git-archive) for tree selection and the Python 3.12 [zipapp documentation](https://docs.python.org/3.12/library/zipapp.html) for archive execution. SPDX maintains the [MIT license entry](https://spdx.org/licenses/MIT.html). The [REUSE specification](https://reuse.software/spec-3.3/) describes version 3.3 conventions for marking copyright and licensing information.

A follow-up question is whether independently exported archives from the same tag preserve both import behavior and byte identity across two operating systems. Freeze the tool versions, file ordering, line-ending policy and timestamps. Compare behavior and bytes separately. One unequal verified digest refutes byte reproducibility for that protocol even if imports and CLI results agree. Preserve both build records and identify which ZIP entry or metadata field accounts for the change.
