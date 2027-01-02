import VersoManual
open Verso.Genre Manual

#doc (Manual) "A Reproducible Command Line" =>
%%%
authors := ["AItoBit"]
%%%

# Make the checkout part of the experiment

A command works in the directory where it was written and fails in a clone named with spaces. A second version writes a partial file when a subprocess exits early. Building the same output in two shells is a useful test because each shell has a different syntax for passing arguments, handling exit status and redirecting data. This book implements one small release command in Bash and PowerShell and verifies the results from two fresh Git clones.

You need basic paths, quoting and the meaning of a Git commit. Our artifact is a tar archive of tracked source at the checkout's HEAD. The archive-format choice and the prefix inside it are fixed. No temporary source tree or installed application is needed. If you extend the project to code generation or compilation, track the compiler, environment and inputs too. The fact that Git can reproduce a small archive does not establish that a compiler will reproduce an executable.

# Define build and test without guessing the inputs

Both programs take an operation, a checkout path and an artifact path. The build command first checks tracked changes against HEAD. If the check finds a difference or Git fails, the command stops. Untracked files do not participate in the selected tree. A test command performs the same source check, creates a temporary candidate, then compares the candidate with the supplied artifact byte for byte. The comparison returns failure if the artifact is missing or differs. It does not modify the candidate's destination on either outcome.

Use Git's archive command with an explicit tar format and a fixed internal prefix. Git reads the commit tree and uses commit-related archive metadata. Two clones of the same fixture have the same relative paths and blobs and, on the tested runner, generate the same bytes. The laboratory also extracts the committed greeting and checks its content. This helps catch a pair of equally wrong build scripts that forgot to include the expected source.

A modified worktree can mislead a reader about what was built even though the archive input is HEAD. For that reason the program rejects tracked changes. It assumes an otherwise ordinary repository with no concurrent changes of HEAD during the command. A production command can pin the resolved commit explicitly and recheck inputs. Untracked results are excluded by the archive command and do not make a healthy build look dirty.

# Pass arguments without concatenating commands

In Bash, quote each expansion whose value is intended as one argument. The path containing spaces must travel as a single piece after the directory option. The artifact is opened via a quoted redirection. Unquoted parameter expansion can split a path into multiple fields or expand wildcard characters. `git` would then receive a different command even if the printed string looks plausible.

PowerShell accepts a native argument array for the tracked-change check. The archive path needs a separate concern: it is binary output. Launch Git using the runtime's process API, append one value per argument to its argument list, and copy its standard output stream directly to a temporary file. A text pipeline could reinterpret line endings or encodings. The process exit code remains visible after copying the stream and waiting. Check it before replacing the final artifact.

A nonzero exit from Git must be surfaced by the wrapper. The Bash invocation uses strict error handling and a cleanup trap. The PowerShell invocation checks the native exit code and throws on failure, with cleanup in a finally block. Neither method depends on matching a localized error message. Tests assert success or failure with output status rather than scraping warnings.

# Commit a replacement only after success

Construct the candidate in the same destination directory before promoting it to the artifact's pathname. Naming a temporary file uniquely prevents unrelated launches from choosing the same staging path. The final move only runs after Git succeeds. A failed attempt removes only its temporary file. In the laboratory, deliberately dirty one clone and also submit a path that has no repository. Each attempt leaves a previously built archive intact. The two shell programs independently reject a corrupted test artifact.

The Lean model in `lean/Release.lean` describes this as a state transition on an optional byte list. An error returns the existing state. Success installs the candidate. The theorem `failure_preserves` follows immediately by reducing the error branch. The theorem `successful_replaces` reduces the success branch. These statements assume the implementation maps observed process failures to errors before reaching the move. They do not model process crashes or the details of filesystem persistence.

The equality theorem `match_exact` proves that the abstract Boolean comparison succeeds exactly when the lists agree. The theorem `same_tree_same_archive` uses determinism of the abstract archive function and equal inputs. The experiment checks whether the actual Git invocation implements those premises for the selected source, runner and fixed options. The function theorem alone cannot constrain an archiver that reads wall time or unspecified environment state.

# Measure the work and delimit the claim

Creating the archive takes time proportional to its input and output bytes plus Git's tree traversal. The Bash test streams a byte comparison. The PowerShell lab reads both small archives into memory before comparing, so its working memory is linear in archive size. For a much larger release use a chunked comparison with exact stream-length checks. Time and memory were not benchmarked here. The tested claim is byte agreement for clean clones plus negative behavior for known invalid inputs.

Run `bash code/check.sh` and inspect the recorded versions, file list and laboratory outcomes. The suite uses a fixed commit date and the same commit contents. It checks two clean clones with different absolute paths. The negative cases identify the shell and error category. The tar member check confirms that a nested filename with spaces exists and contains the exact committed bytes.

# Exercises and worked solutions

**Preserve the spaces.** What should Git receive after the checkout flag for a directory named clean bash clone? It receives that entire pathname as one argument. In Bash the quotes preserve argument boundaries. PowerShell passes one string through the argument list. The native clones and archive-member check exercise the result. In Lean, `distinct_args` checks the four-element model for an arbitrary path.

**Keep a good artifact.** Build once, then rerun on a dirty clone with the same destination. The expected result is a failed command and byte-identical prior output. The refusal occurs before the final move. Both shell tests check the failure and compare the previous output. `failure_preserves` verifies the abstract transition.

**Notice a changed byte.** Compare an archive with a damaged copy. Both test commands must fail. The solution is equality of length and every byte, with no implicit conversion to text. `differing_byte_exercise` gives a concrete witness and `match_exact` gives the general specification. The shell harness tests corrupt bytes after both successful cross-checks.

# Try a stronger reproducibility claim

Would independent operating systems produce the same archive given the same pinned Git version, tree, locale and archive options? Create a matrix with clean Windows and Linux clones and vary only one environmental factor per pair. Use filenames valid on both platforms and then deliberately add an unsupported name to see where the premise breaks. Compare archived bytes and member metadata separately. A reproducible mismatch under matched conditions refutes the cross-platform claim. The current evidence covers both shells on one runner.

The [Git archive documentation](https://git-scm.com/docs/git-archive) defines commit-tree and archive behavior. Microsoft's [PowerShell automatic variables](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_automatic_variables?view=powershell-7.4) documents native exit status. The complete wrappers and the clean-clone harness are in the volume's code directory.
