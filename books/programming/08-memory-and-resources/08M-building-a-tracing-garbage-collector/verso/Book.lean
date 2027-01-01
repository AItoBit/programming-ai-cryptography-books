import VersoManual
open Verso.Genre Manual

#doc (Manual) "Building a Tracing Garbage Collector" =>
%%%
authors := ["AItoBit"]
%%%

# The cycle that stays after its owner goes away

A small interpreter allocates records with pointers to other records.
Two records refer to each other. Their client has stopped referring to
either record, but each still has an incoming edge. Counting incoming
edges alone would keep both. Instead, ask which records the interpreter
can still name by following references from a known root.

You will add tracing to an interpreter with a new-object instruction,
a link instruction, a root register, an instruction that clears that
register, and an explicit collection instruction. Start by tracing two
short cycles on paper. Then run the same heap in C and Zig and compare
each implementation to a separate reachability algorithm. Finally,
reproduce a pause chart from recorded data. The prerequisites are arrays,
loops, integer indices and basic directed graphs.

# A heap and an interpreter boundary

The heap holds 256 fixed slots. A live slot has two outgoing positions,
each either an index or minus one for no edge. The root register has
the same representation. Creating a node initializes both edges.
Linking refuses an inactive destination. Replacing the root with an
active node is allowed, and dropping the root makes it absent. The
interpreter changes no roots or edges during collection.

The collectors also validate the whole live graph. An active node
that names an inactive or out-of-range destination is a refused input.
Likewise for an invalid root. Both collectors return minus one on such
input before modifying the heap. This is useful even though
the ordinary bytecode driver constructs legal heaps. The refusal test
directly corrupts a fixture's index as data and checks that the
collector stops before reclaiming the occupied slot.

If a root is absent, the reachable set is empty and the next valid
collection reclaims all active slots. An inactive slot may be reused
by a later allocation. The prototype is single-threaded and keeps no
external references other than the interpreter register and live heap
edges. It supplies neither a concurrent marking protocol nor finalizers.

# Make discovery unique before using a fixed work list

Mark the root and put it in a stack if it exists. While the stack has
entries, pop one and inspect both outgoing positions. For each nonempty,
unmarked destination, mark it immediately and then push it. Each
successful push discovers a distinct live slot. At most 256 distinct
slots can be discovered, which makes the fixed work array sufficient.
Marking on the pop instead would allow several predecessors to enqueue
the same destination before its first visit.

Every marked vertex is reachable. Initially only the root is marked.
Each later addition uses one outgoing edge from a reachable vertex.
At termination the marked set is also closed under every edge out of
a marked vertex, because each such vertex has been popped and
examined. Inducting over path length now proves that every reachable
vertex was marked. A final sweep frees exactly the active, unmarked
slots. This argument relies on the absence of graph mutation while
the collector operates.

A mechanical witness is a four-node heap with edges between zero and
one in both directions, and between two and three in both directions.
The root names zero. The first traversal marks zero and one. Sweeping
two and three is correct even though their incoming edges were not
zero. Collecting again reclaims nothing. Dropping the root and
collecting again releases the remaining pair.

# Why a different oracle matters

The interpreter's cross-check scans the whole graph repeatedly. It starts
from the root and adds any destination of a currently reachable source.
A scan that makes no additions finishes the process. This is a
different queue discipline and does not share the collectors' worklists,
mark-on-enqueue rule, or sweep loop. The checker compares the active
state of every slot after a collection rather than the reclaimed count
alone. Swapping a live and a dead slot could otherwise leave the count
unchanged and pass the test.

In Lean, Reach is the inductive closure of the root under graph edges.
[TracingHeap.containsReachable](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08M-building-a-tracing-garbage-collector/lean/Tracing.lean#L7) assumes the marked set contains the root
and is closed along edges. For a reachable root the seed premise is
the proof. For an extended path the inductive hypothesis gives
membership at its source, and closure gives membership at the destination.
[TracingHeap.sweepExactlyMarked](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08M-building-a-tracing-garbage-collector/lean/Tracing.lean#L17) proves that the abstract sweep retains precisely
the active marked nodes. [TracingHeap.sweepPreserves](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08M-building-a-tracing-garbage-collector/lean/Tracing.lean#L21) combines these results
under the same premises. The theorem proves a safety property of
a closed mathematical mark set. It does not prove the native
collector reaches closure as compiled. That correspondence is addressed
with the algorithm argument and executable fixture checks.

[TracingHeap.markingTwice](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08M-building-a-tracing-garbage-collector/lean/Tracing.lean#L32) shows that the discovery marker is idempotent.
The actual bounded arrays, pointer layout at the foreign-function
boundary and POSIX timer are outside the proof. C and Zig separately
implement validation and collection behind one C-compatible interface.
The interpreter, graph oracle and clock harness are shared C code.
Native result agreement is useful precisely because the two collector
implementations use the same independently measured workload.

# Account for the two different costs

Let H be the heap capacity, R the number of reachable records, and
A the number of outgoing positions of reached records. Mark work
is proportional to R plus A for this work-list implementation.
Both validation and sweep scan H slots. They do not go away
when the heap is almost empty. The collector uses H marks and space
for at most H indices. The repeated-scan oracle can scan the graph
once for each new mark on a poorly ordered chain. It was selected
for simplicity and independence, not as a competitive timed collector.

One measured pause spans only the collection instruction. Heap
construction, warm-up control, loop setup and printing happen elsewhere.
The monotonic timer still contributes two calls and any kernel
scheduling that happens inside the measured interval. Pinning to
one logical CPU limits migration but does not eliminate noisy neighbors.
Both prototype binaries executed on the same runner. Their optimization
settings differ, so this comparison does not isolate a language effect.

The data series varies occupancy over 64, 128, 192 and 256 slots.
Half the occupants are in the rooted ring and half are in an
unreachable ring. Thus the sweep capacity stays fixed while reachable
work and occupancy grow together. Twelve warm-up rounds precede
48 timed rounds for each implementation. Within each round the starting
level rotates. The [pause chart](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08M-building-a-tracing-garbage-collector/data/pauses.svg)
shows medians and tenth-to-ninetieth percentile intervals in nanoseconds
from the two raw CSVs. Those intervals describe observations within each
runner series. They are not uncertainty intervals across machines.
The chart excludes the independent oracle so it measures the
collector rather than the test harness's reference traversal.

# Laboratories

## Exercise 1 · Reclaim a disconnected ring

Build the four-node example in the interpreter. Find the exact active
slots after two consecutive collections, then after dropping the root.

**Solution.** The first collection retains zero and one and frees two
and three. The second frees none. With no root, the following call
frees zero and one. [TracingHeap.exerciseCycles](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08M-building-a-tracing-garbage-collector/lean/Tracing.lean#L46) gives the finite abstract
calculation, and both executable collectors are checked against
the whole active-state vector.

## Exercise 2 · Count discoveries when two edges agree

Give node zero two references to node one, and arrange for node one to
refer back. How many work-list insertions are needed? When should the
marker be installed?

**Solution.** Two insertions are sufficient. Mark zero before pushing
it. Its first edge discovers one and installs the mark, so its
second edge makes no insertion. One's back edge finds zero marked.
[TracingHeap.exerciseDuplicate](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08M-building-a-tracing-garbage-collector/lean/Tracing.lean#L50) checks the idempotent discovery
step. The executable ring generator duplicates each outgoing
edge on purpose.

## Exercise 3 · Reject a bad index and interpret a pause chart

Predict the result for a positive out-of-bounds edge on an active
slot, and find what a valid collection with no root retains.
Use the recorded CSVs to compare median and dispersion as the
heap fills. Does the chart separate reachability from occupancy?

**Solution.** The invalid graph returns minus one and is not
swept. [TracingHeap.exerciseInvalidEdge](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08M-building-a-tracing-garbage-collector/lean/Tracing.lean#L65) checks the corresponding abstract refusal. A valid graph with no roots retains no active slots, including
in the empty-heap case. [TracingHeap.exerciseSweepBoundary](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/08-memory-and-resources/08M-building-a-tracing-garbage-collector/lean/Tracing.lean#L53) computes the
corresponding sweep boundary. The chart keeps the full heap
capacity fixed, but reachable count rises with occupancy. No
trend in it can separate the two effects. To do so, hold one
of those variables fixed and vary the other. Reproduce the
recorded computations with the following commands.

```
bash code/check.sh
python3 code/plot.py
cd lean && lake build
```

# A sharper follow-up

Test the claim that the fixed sweep dominates the pause for sparse
heaps. Hold capacity and occupancy constant while varying the
number of reachable edges, and then vary capacity separately.
Compare multiple starts of both binaries and keep raw elapsed
times. If duration rises materially with reachable work in the
sparse cases, that falsifies a sweep-dominance explanation for
those settings. Also measure a no-collection interval containing
the same timing calls, to see whether apparent improvements
are small compared with timer overhead.

# References

J. McCarthy, [Recursive Functions of Symbolic Expressions and Their Computation by Machine, Part I](https://www-formal.stanford.edu/jmc/recursive.pdf), The 1960 storage recovery discussion motivates trace roots and
marking in an interpreter.

[Zig 0.15.2 Language Reference](https://ziglang.org/documentation/0.15.2/)
documents the fixed arrays and C ABI used by the native module.
[Linux clock manual](https://man7.org/linux/man-pages/man3/clock_gettime.3.html)
describes the clock measured by the common harness.
