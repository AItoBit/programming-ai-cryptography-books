import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can a Compiler Choose a Module Boundary?" =>
%%%
authors := ["AItoBit"]
%%%

# A boundary is a prediction

A small data service begins life as one program. Its ingestion path decodes
and normalizes records before indexing them. Its query and reporting path
looks up records and combines or formats the result. Two engineers suggest
compiling those responsibilities separately. Another asks whether a program
could infer the boundary from what developers actually changed and which
functions actually ran together.

A good partition might make incremental compilation faster, let the optimizer
see a hotter pair of functions in the same module, or make maintenance
easier. These are different outcomes. This book tests the first two in a
small experimental system. It compares a specified human grouping with a
proposed joint grouping and an ablation using change history alone.

You should be able to read a Git commit, a directed function call graph
and a little LLVM IR. No compiler pass or external build service is needed.
Python creates the experimental inputs, runs the optimizer and gathers the
measurements. LLVM assembles and optimizes the modules and executes the
workload as native code.

# Describe the workload before asking the compiler

There are six nodes, `decode`, `normalize`, `index`, `lookup`, `combine`
and `format`. To keep behavior directly checkable, each function computes a
small linear expression on a 64-bit input and combines its children's
results with XOR. The names label stages in a toy processing graph. They do
not imply real text decoding, indexing or database behavior.

The interface accepts a seed, an invocation count and a mode. Modes zero
through two choose `index`, `combine` or `format`. Mode three rotates through
those three roots. The input for invocation `i` is `3*i+seed`. The driver
adds those outputs as unsigned 64-bit values. Its loop accumulates modulo
2^64. For an empty workload it returns zero before calling a root.
Only those four modes are valid. The Python entry point rejects other modes.
The tiny native function has an unreachable default branch and is called
only after that validation in the reproducible experiment.

The human layout puts decode, normalize and index together as an
ingestion module. Lookup, combine and format are in the second module.
Every candidate layout preserves the same ABI, signatures and constants
for a given revision. Inter-module edges become declarations in one
module and definitions in another. Intra-module edges expose both bodies
to the same compilation unit.

# Observing source changes and dynamic calls

The experiment generates a real temporary Git repository from a published
fixture. One commit initializes the six nodes. Twelve commits then modify
one or more coefficients, and six later commits are held out for
evaluation. Dates and authorship are deterministic. The analyzer reads
the real commit IDs and file lists back with Git. These commits are
synthetic events with deliberate coupling patterns and are not presented
as history from a production project.

For each training commit, add one to the co-change count of each pair
of affected functions. A commit that touches one function contributes no
pair. A three-function commit contributes three. This simple score ignores
rename history and author identity. In a larger repository, mass
formatting or code generation could dominate it, so commit filtration
would be an explicit experimental decision.

For the second input, the emitted LLVM program includes a counter
increment immediately before each call from one stage to another. The
instrumented shared object runs on a CPU. Python reads the 36 counter cells
through a native interface and verifies them against a separate recursive
execution of the source graph. The CSV preserves the nonzero directed
edges. The optimizer treats the total counts in both directions as an
undirected affinity. Instrumentation is used for classification only.
The executable being timed contains none of these counter calls.

A call that occurs often may be expensive to cross, or it may be so cheap
that a well predicted direct branch has little cost. A pair that co-changes
often may save a compilation by sharing one file, or it may cause expensive
recompilation of unrelated functions. The observed graph specifies a
surrogate objective. Measure build time and runtime separately to check
whether this surrogate predicts either.

# Enumerating the possible boundaries

Let an undirected pair have co-change count `h` and combined call count
`t`. Its weight is `20*h + floor(t/16)`. The bucket keeps frequent dynamic
calls from overwhelming a small history. Both constants are fixed
experimental inputs. The cut score sums weights of edges whose endpoints
sit in different modules.

We require two modules of three nodes each and fix decode in the first.
Swapping the labels of modules negates both endpoint labels. An edge crosses
after the swap exactly when it crossed before. Thus fixing decode removes
only redundant labelings. There are ten choices, since the remaining two
members of the first module are an unordered pair from five nodes.
The solver enumerates them all and sorts first by score and then by the
recorded labels. It also performs the same search with call weights zero.

For `n` nodes and `m` observed pairs, exact enumeration costs
`O(m*choose(n-1,n/2-1))` for even `n`,  before sorting. One does not need
to sort to find just the minimum, but storing the sorted table makes
ties and nearby candidates auditable. For each commit touching `k`
functions the co-change pass enumerates `k*(k-1)/2` pairs. The dynamic
instrumentation uses a quadratic dense counter matrix, suitable for this
fixture. Real large call graphs commonly need sparse edges and a heuristic
partitioner. Such a heuristic would need its own optimality or quality
comparison.

The mathematical definitions are [`ModuleBoundary.weight`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L15) and
[`ModuleBoundary.cut`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L17). The Boolean identity for negating both labels
proves [`ModuleBoundary.cutComplement`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L25), by induction over the edge list.
[`ModuleBoundary.choicesFrom`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L37) generates the ten unordered pairs and
[`ModuleBoundary.allCandidateScores`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L60) checks each candidate against 67.
[`ModuleBoundary.exerciseMinimum`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L65) lifts that bounded computation to any
member of the candidate list, rather than trusting a printed sorting
result. It establishes a minimum for the included weights.

# A fair compilation comparison

Each layout compiles two program modules and the same driver. The harness
uses `clang -O2 -fPIC -x ir -c` on each module, then links its objects with
`clang -shared` and no LTO. The driver exports a native function. The Python
harness loads that function directly and times the call, without timing
process startup or compilation in the runtime sample.

For each proposed change, the edit affects the same function's coefficient
for all layouts. The build runner compares the generated IR with its prior
copy. Equal source retains its object, changed source is compiled, and the
library is relinked. An unchanged follow-up checks that the build runner
reuses everything. Checking exact checksums on the new shared object after
each edit guards against accidentally loading the old revision. We count
compiled modules alongside wall-clock build times to keep mechanical
invalidation distinct from elapsed time.

The model theorem [`ModuleBoundary.rebuildComplement`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L77) shows that swapping
module names does not change the number of affected modules for a fixed edit.
For the actual held-out sequence, [`ModuleBoundary.exerciseHoldout`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L85) computes
eight affected modules per replay for both partitions. This is an abstract
rebuild count. The correspondence with the launched compiler processes is
checked in the harness, and actual link times are measured rather than
deduced from that count.

# Results on the held-out changes

The runner collected 1,165 actual internal calls from the training profiles.
The supervised human layout has cut score 124. The combined optimizer
chooses decode, lookup and format for its first module and gets 67.
The history-only method chooses the same boundary. Thus this fixture does
not demonstrate that adding the call trace improves the recommendation.

All nine trials replayed each of the six held-out edits for each of three
layout labels. The 162 incremental and 27 execution observations came
from Clang 17.0.0, Python 3.12.16 and Git 2.56.1, on one pinned logical CPU
of an AMD EPYC 9V45 Linux worker. The code archives the exact LLVM revision.
Median build times were 34.142 ms for human, 33.939 ms for combined, and
35.036 ms for history-only. Median times for the 393,216-input mixed runtime
workload were 1.696, 1.852, and 1.847 ms, respectively.

A paired ratio compares the same trial and, for builds, the same held-out
edit. The median combined/human ratio was 0.995 for builds, with inclusive
quartiles 0.738 and 1.305. The analogous runtime ratio was 1.152, with
quartiles 0.622 and 1.226. The proposed layout was slower in five of nine
paired runtime observations. Both layouts compiled eight modules over each
held-out replay. The data support the cut comparison but do not establish
a reliable runtime or compilation win. The identical group under two
experimental labels also shows that repeated measurements of the same code
can vary appreciably.

These are elapsed measurements from one environment with nine blocks.
They do not isolate individual call overhead, cache effects, dynamic
linker effects, CPU frequency changes, or allocator effects. They also
do not measure architecture quality or source maintenance for a real
repository. The experiment preserves one per-trial record and its exact
checksum rather than collapsing uncertainty into a single percentage.

# Laboratory and solutions

## Exercise 1 · Recalculate an edge

The decode–lookup pair appears together in four training commits and sees
255 calls. Compute its weight. Then explain why a call in the reverse
direction would affect the same answer.

**Solution.** Floor division gives 15 complete buckets of 16. Four commits
give 80 history points, so the total is 95. Each pair is unordered and the
trace term sums both directions before rounding. Swapping the observed call
direction does not change the sum. See
[`ModuleBoundary.exerciseWeight`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L47). The corresponding Python solution is
the weight check in `code/check.py`; it uses the actual compiled trace
and commit-diff fixtures.

## Exercise 2 · Verify the claim of a minimum

Find the highest-weight crossing pair under the chosen layout and compare
the score after swapping module labels. Verify that every canonical
candidate has a score at least as large as the published minimum.

**Solution.** In the candidate with decode, lookup and format together,
the crossing weights are 12 for decode–normalize, 9 for lookup–combine,
and 46 for combine–format. Thus the cut totals 67 and combine–format
is the largest crossing edge. Swapping labels leaves the same three edges.
The Lean declarations [`ModuleBoundary.cutComplement`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L25) and
[`ModuleBoundary.exerciseMinimum`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L65) establish those properties for the cut
and finite candidate space, respectively. The Python solution enumerates
all possibilities and recomputes the complement of each one.

## Exercise 3 · Preserve behavior while changing recompilation

Compute the return values for the three single-query modes when the input
is 3. Then find one held-out edit that crosses the human boundary but not
the inferred one, and one that does the reverse. Does either layout win
the held-out compile count?

**Solution.** At the observed training revision, decode gives 24.
Normalize computes 25 XOR 24, giving 1. Index computes 29 XOR 1,
giving 28. Lookup gives 42 XOR 24, which is 50. Combine computes
44 XOR 50 XOR 28, giving 2. Format computes 57 XOR 2 XOR 50, giving 9.
The native driver returns 28, 2 and 9 for the three modes.
[`ModuleBoundary.exerciseWorkload`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L130) computes those exact fixtures in Lean.
In the held-out history, changing decode and lookup crosses the human
partition only. Changing combine and format crosses the inferred partition
only. Their entire held-out sequence requests eight object compilations
under either partition, as formalized in [`ModuleBoundary.exerciseHoldout`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L85).
The complete solutions pass data from Python into the checked-in LLVM
modules compiled locally, compare values, and analyze the saved timing pairs.

```
python3 code/check.py --clang clang
python3 code/run.py --clang clang --output /tmp/06f-observed
python3 code/analyze.py /tmp/06f-observed
cd lean && lake build
```

The theorem [`ModuleBoundary.layoutAgrees`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06F-can-a-compiler-choose-a-module-boundary/lean/Boundary.lean#L110) states that a dispatcher choosing
between two modules preserves the abstract meaning if each module
implements the expected values on its own members. The fixture tests
check that hypothesis for representative executable inputs and each
recorded edit. The Lean layer does not establish an LLVM compiler
refinement, executable equivalence for all 64-bit inputs or ELF linking
correctness.

# A research question with a way to say no

On a real project, can a combined score learned before a release predict
p95 full incremental build time on the subsequent changes better than a
history-only score? Pre-register the score weights, choose a time split,
retain at least two independently maintained human layouts, and use the
same compiler and worker for paired replays. Save work from the compiler
such as object counts and input byte sizes. If the combined method does
not beat history-only on held-out paired measurements, the claim fails.
If the same effect vanishes after removing large cleanup commits, that
shows the original coupling measure was sensitive to the event definition.

# References

D. Beyer and A. Noack, [Clustering Software Artifacts Based on Frequent Common Changes](https://www.sosy-lab.org/research/pub/2005-IWPC.Clustering_Software_Artifacts_Based_on_Frequent_Common_Changes.pdf),
IWPC 2005. This work motivates extracting a co-change graph from history.

[LLVM Language Reference, 17.0.1](https://releases.llvm.org/17.0.1/docs/LangRef.html)
describes module structure, linkage, calls and the semantics of the IR
used by the fixture. The runner records the exact 17.0.0 derivative.
[Clang 17 ThinLTO documentation](https://releases.llvm.org/17.0.1/tools/clang/docs/ThinLTO.html)
describes a cross-module optimization mode excluded from this experiment.

[Git 2.54 log documentation](https://git-scm.com/docs/git-log/2.54.0)
describes traversal of commit history. The runner uses Git 2.56.1 and
verifies the exact diff records it receives.

[Python 3.12 ctypes documentation](https://docs.python.org/3.12/library/ctypes.html)
documents the native calls used by the harness.
