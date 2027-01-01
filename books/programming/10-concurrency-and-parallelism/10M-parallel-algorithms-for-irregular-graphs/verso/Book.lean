import VersoManual
open Verso.Genre Manual
#doc (Manual) "Parallel Algorithms for Irregular Graphs" =>
%%%
authors := ["AItoBit"]
%%%

# A frontier of one can contain thousands of edges

Suppose a network query begins at the central hub of a star.
There is only one vertex in the first frontier, but its adjacency
list contains 32768 neighbors. Give each of four workers an
equal number of frontier vertices and three workers start idle.
On a rectangular grid, most vertices have similar degrees and
equal numbers of vertices are a better proxy for work. The
question in this book is how to measure those differences
without confusing a balanced work assignment with speedup.

You will compare a serial breadth-first queue with two
frontier implementations in C++ and OpenMP. You need adjacency
lists, shortest paths in unweighted graphs, basic atomics and
an understanding of thread teams. The mathematical proof
concerns layers and position partitions. The compiled experiment
also measures actual CPU wall time and edge-scanning counts.

# Put a boundary between distance layers

The input is an undirected multigraph represented by adjacency
lists of vertex indices. An edge traversal means reading one
adjacency entry. An undirected edge therefore supplies two
entries, and a self-loop in the fixture supplies two entries
to one list. The graph does not change while searching.
A source must be a valid vertex. Distances of unreachable
vertices stay at minus one.

The baseline initializes the source's distance to zero and
pushes it into a FIFO. On extracting a vertex at depth d,
test each neighbor. If its distance is unset, set it to d
plus one and enqueue. The FIFO places all vertices of depth d
before any newly discovered vertex of depth d plus one.
Therefore the first discovery of a vertex finds its shortest
distance. If the queue drains, a vertex with no finite recorded
distance has no path from the source. Otherwise, the first
edge from a reached vertex to an unreached one would have
caused a discovery when scanned.

The parallel algorithm processes one complete frontier at
a time. Its workers know the same d. An unset distance is
claimed with one atomic compare-and-exchange operation. A
successful worker records the neighbor in its local next
frontier. A losing worker reads the fact of discovery, but
does not publish that neighbor again. At the end of the
parallel region, merge all local results and begin the new
layer. Synchronization is needed between layers to prevent a
longer path from first claiming a distance while a shorter
layer is still being processed.

The atomic update can use relaxed memory ordering here.
Its role is to select one writer to a distance slot.
It does not publish non-atomic payload to another worker.
The thread team joins before its private output lists are
consumed, and the next frontier is then immutable during the
following parallel region. Do not carry that memory-order
choice into a design that also reads newly published payload
without suitable synchronization.

# Two distributions of the same edges

For vertex partitioning, slice the frontier positions into
adjacent intervals, using integer division of the product of
the number of positions and the worker rank by the team size.
Each worker processes every adjacency entry of every owned
vertex. The scheme can be cheap and has good locality for a
vertex with a small adjacency list. If the frontier has fewer
vertices than workers, some slices are empty.

For edge partitioning, build a prefix sum of vertex degrees in
frontier order. Regard all adjacency entries as a long logical
array. Slice its edge positions by the same rule. The worker
finds the containing vertex of its first position by upper bound
in the degree prefix and advances as positions cross a
boundary. Repeated prefix values correspond to empty adjacency
lists. A worker with an empty slice never locates an edge.
The final prefix value is the total number of entries in the
layer and is outside the valid position range.

Adjacent slices share endpoints and have no shared interior.
Because each interval includes its left endpoint and excludes
its right, every valid position belongs to exactly one slice.
The work counts differ by at most one entry: write the number
of entries as a multiple of the team size plus a remainder.
Each interval receives the quotient plus an extra entry on
exactly those boundaries that absorb a fractional remainder.
No result needs an ownership tie-break at the position level.
A vertex distance can still be contested by several distinct
edges, which is why the atomic claim remains necessary.

Vertex partitioning scans every reachable vertex once and each
of its adjacency entries once, aside from launch, merge and
instrumentation overhead. Edge partitioning adds degree
prefix construction of linear cost in the entire frontier,
and one logarithmic starting search per worker with nonempty
work, per layer. Neither partition escapes the layer barrier.
A long skinny graph might spend most of its time in these
barriers, even when every layer has evenly assigned work.
All local output vectors together grow with the new frontier.
The edge prefix needs linear storage in the old frontier.

# Prove what the layer invariant says

The Lean predicate `Reach` represents a path of at most a
given length, either by carrying forward old reachability or
extending a previous path through one edge. `reachMono`
allows the bound on path length to increase. The theorem
`newNeighbor` assumes that a predecessor is reachable with
the old bound, the edge to the candidate exists, and the
candidate was not reachable at the old bound. Extending the
predecessor path yields the new bound. Any shorter path would
be reachable at the old bound by monotonicity, contradicting
the freshness hypothesis. This is the implication needed to
justify a first discovery under a correct layer schedule.

The toy atomic state in `claim` has an unset and a set case.
`oneClaim` establishes that a second claim on the resulting
slot keeps the first distance and fails. `splitNoLoss`
models reconstruction at a list boundary. Neither theorem
formalizes the C++ implementation or the OpenMP memory model.
The program tests the distribution of scan counts and compares
all distances with the independent FIFO trial by trial.

# Measure imbalance and time separately

```
bash code/check.sh
(cd lean && lake build)
```

The benchmark graphs are a star with 32768 leaves and a
rectangular grid with 48 rows and 48 columns. Begin at the star
center or a grid corner. Use one and four threads and five
repetitions per method, graph and worker count. Alternate
method order and warm each mode once. The run durations
include distance initialization, local buffers, prefix work
if used, synchronization and final result materialization.
They exclude graph creation, serial verification and CSV
output. Each per-level row records frontier size, successful
discoveries and edge counts for each actual worker.

For a nonempty scan, define the weighted imbalance as the team
size times the sum of maximum worker counts per layer divided
by the total scan count. This summarizes excess critical-route
work count without letting a tiny frontier dominate the whole
measurement. One means equal counts in each layer. Four is
an upper bound for four workers. A level with no edge entries
contributes zero to numerator and denominator. A graph with
no scanned entries would have an undefined ratio and belongs
in correctness tests rather than the ratio table.

The analysis independently checks raw counts against 65536
adjacency entries for the star and 9024 for the grid. Every
vertex in these two graphs is reachable. Grid distances from
the corner follow Manhattan distance because each edge changes
one coordinate by one unit. The star distances from a leaf
are zero at the leaf, one at the hub and two at every other
leaf. Additional inputs cover isolated vertices, duplicate
entries, self-loops, invalid sources and invalid worker
counts. Forty-eight seeded small graphs supply adversarial
adjacencies for both parallel policies.

Read the per-run median and range in the generated summary.
They are observations from the recorded host and its allowed
CPU affinity. The five repeats share a binary, generated
graphs and the same process, and are not independent
hardware trials. The count metric does not measure cache
misses, false sharing, OpenMP scheduling overhead or CPU
frequency. A method can improve imbalance and lose time if
prefix construction and barriers dominate. A testable follow-up
varies maximum degree at fixed edge count and independently
measures synchronization and prefix preparation. Reject a
pure load-count explanation if controlled runs with similar
counts still have systematically different timings.

# Exercises and solutions

## Split the hub

At the star center there are 32768 entries and four workers.
Cut by vertex and one worker scans all the entries. The maximum
worker count divided by the mean is four. Cut by edge and each
worker scans 8192 entries. `exerciseStar` checks the integer
arithmetic and the raw level-zero record checks actual execution.
The second layer has 32768 low-degree vertices and can already
be balanced by vertex partitioning. This explains why the
one-level factor of four and the whole-run imbalance differ.

## Check an empty slice

Take a frontier representation with two positions and try
splitting after a position count of four. The first part
contains both positions and the remainder is empty. The
checker must not use the invalid start of an empty slice as
an adjacency index. `exerciseTrailingEmpty` and
`splitNoLoss` check the list facts. In the native lab the
isolated one-vertex graph has no edges. The C++ code's strict
first-before-last guard prevents offset lookup.

## Make two edges race

Two vertices at depth two both lead to the same unset neighbor.
The winner marks depth three and emits the neighbor. The
loser does not emit it. Under the layer invariant, either
winner chooses the same distance, so the next frontier can
vary in order without changing the distance vector.
`exerciseClaimRace` verifies the modeled pair of attempts.
The repeated-edge native fixtures and scan accounting check
the selected implementation. A different algorithm that
allows two depth layers to claim concurrently would require a
new correctness proof.

# Primary references

The [OpenMP 5.2 specification](https://www.openmp.org/spec-html/5.2/openmp.html)
defines parallel regions and synchronization at their boundaries.
Merrill, Garland and Grimshaw, [Scalable GPU Graph Traversal](https://research.nvidia.com/publication/2012-02_scalable-gpu-graph-traversal),
PPoPP 2012, uses prefix sums for fine-grained work management
on irregular graphs. This lab reconstructs the edge-partition
idea on CPU, without claiming to reproduce its GPU results.
Beamer, Asanovic and Patterson,
[Direction-Optimizing Breadth-First Search](https://www.scottbeamer.net/pubs/beamer-sc2012.pdf),
SC 2012, changes traversal direction to reduce work on some
frontiers. Here both policies scan the same outgoing entries,
so comparisons isolate their partition schemes.
