import VersoManual
open Verso.Genre Manual
#doc (Manual) "Column Stores Across Architectures" =>
%%%
authors := ["AItoBit"]
%%%

05P · Compare row-wise and column-wise projections for a scan and a grouped sum. Reproduce both queries and reason about what a result on a second processor does and does not establish.

# A query does not need all the bytes in a row

A table stores a key, a value and four unrelated fields. The query checks the key and adds the value. In a row layout the accessed fields travel with unrelated bytes. In a column view the two required fields lie in separate contiguous buffers. Fetching fewer useful cache lines can matter, but each layout also has its own loop, instruction code and memory traffic. The engineering task is to separate the exact answer from the performance observation.

The reader needs basic C++ or Rust arrays, a familiarity with SELECT and GROUP BY, and elementary statistics. We provide native implementations in both required languages, an executable SQL file and a Python harness for generation, plan capture, comparison and statistical aggregation. The query space is narrow so that two processors can receive the same procedure. No production database or column compression is involved.

# Define the workload before looking at time

The deterministic generator gives row i a key equal to (37 times i plus 11) modulo 97 and a value equal to (19 times i plus 5) modulo 101. The unused fields are i through i plus three. Each run evaluates tables of 4,096 and 1,048,576 rows and cutoffs 0, 49 and 97. The scalar scan filters key strictly below cutoff and adds the surviving values. The grouped scan adds them into eight slots by key modulo eight. Integer results fit the common native and SQLite types for the stated sizes. The SQL code coalesces an empty scalar sum to zero and fills absent group slots with zero in the validation layer.

The row view retains six 64-bit fields, so its nominal per-row footprint is 48 bytes in the native programs. Only the key and value columns are retained in the projected view, with 16 useful bytes per row. These figures exclude allocations, instruction fetches and cache-line effects. At the large size the raw arrays cover 48 MiB and 16 MiB respectively. Whether either working set is resident depends on shared caches, the runtime environment and the round order. Both views are kept resident in memory for alternating timed scans, and neither data loading nor allocation is included in those times.

## Lab 1 · Derive a result by hand

Use four keys 0, 8, 9 and 49 with values 7, 11, 3 and 20. At cutoff 49, compute the scalar sum and the first two group entries. Which row tests the boundary?

Solution. The first three values survive and sum to 21. Bucket zero receives 18 from keys zero and eight. Bucket one receives three. Key 49 is excluded by the strict inequality even though it would otherwise fall in bucket one. The Lean theorem [`groupedExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05P-column-stores-across-architectures/lean/ColumnStore.lean#L44) checks this example and [`strictPredicateExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05P-column-stores-across-architectures/lean/ColumnStore.lean#L47) checks direct boundary exclusion. The executable suite also compares full eight-component results, including a cutoff of zero which excludes every row.

# Explain the formal equivalence

The Lean model defines a row as a key, value and an ignored payload, then projects each row to its key-value pair. The row sum and column sum are recursive functions using the same contribution predicate. [`projectingPreserves`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05P-column-stores-across-architectures/lean/ColumnStore.lean#L25) establishes that summing over the projected list preserves the exact mathematical result for every cutoff and optional bucket. In the induction step the two head contributions are definitionally the same and the induction hypothesis supplies equality of the tail values. [`rowSumAppend`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05P-column-stores-across-architectures/lean/ColumnStore.lean#L31) shows that evaluating consecutive data blocks and summing their partial results gives the whole-row result. This follows by induction on the first list and associativity of natural addition.

The proof covers the exact mathematical projection, while the implementations store keys and values in separate vectors whose matching positions are initialized together. The tested native programs compare every emitted result against the same deterministic reference. SQLite instead executes a table scan and, for grouping, an engine-managed aggregation. Inspecting the SQL plan distinguishes engine work from the hand-written native loops. The benchmark does not model the optimizer, compiler transformations, integer overflow outside the declared workload or physical data transport.

## Lab 2 · Remove the payload without removing rows

Replace the rows by their two-field representation and show why loop order does not change the count of passing rows. What assumption breaks if one of the two columns is permuted independently?

Solution. Each projected pair is built from one row, and the predicate and increment use only that pair. The proof [`projectingPreserves`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05P-column-stores-across-architectures/lean/ColumnStore.lean#L25) assumes exactly this constructor for projection. Independently reordering the values can assign a different value to a passing key. In an executable variant, compare full group vectors, since scalar sums can survive certain permutations that swap bucket ownership. The strict zero-cutoff boundary also verifies all eight accumulators collapse to zero, as specified by [`emptyPredicate`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05P-column-stores-across-architectures/lean/ColumnStore.lean#L37).

# Interpret paired cache-sensitive measurements

Each native experiment warms both layouts twice, then retains 15 paired samples. Within a pair record which layout ran first, alternating order across pairs. Each paired difference is column time minus row time. A negative value favors the column view for that observation. For each language, size, predicate and query, the harness records the median paired difference and the empirical 2.5th and 97.5th percentiles from 2,000 paired bootstrap resamples of the 15 differences. A bootstrap with this sample size is sensitive to scheduling and dependent rounds. Its interval describes uncertainty conditional on this resampling protocol. It does not establish a confidence interval for a randomly selected processor family.

SQLite is reported separately. The native programs use a monotonic clock per layout operation, whereas the SQLite sample includes query invocation and materializing the result through the Python binding. Do not subtract native and SQLite times to infer an isolated layout cost. SQLite's plan records a full scan of facts and a temporary B-tree for grouping on the tested configuration. The SQL path exists as an independent executable semantics check and an engine baseline.

## Lab 3 · Read a paired interval

Choose one language at cutoff 49 on the large table. Look up the median and endpoints for scan and group, keeping the two operations separate. Why would subtracting two independent medians fail to use the pairing?

Solution. A slow process timeslice can affect both members of the pair. The difference retains their shared observation unit, while separately sorting two samples discards the match. The CSV already records pair ID and order so the calculation can be reproduced. An interval covering zero leaves the effect ambiguous under this limited design. The projection theorem is still valid independently of the sign. No estimate from these samples proves that cache misses caused the difference.

# Results on the two hosted CPU families

The GitHub Actions benchmark executed on x86-64 reporting AMD EPYC 7763 and on AArch64 reporting CPU implementer 0x41 and part 0xd49. Both runners used GCC 13.3.0, Rust 1.100.1 and SQLite 3.45.1, with different Ubuntu GCC package revisions. Each produced 720 checked native observations and 180 checked SQL observations. The raw measurements, metadata and query plans are in the data directory. These were two real CPU runs, with no emulation used.

On the large table at cutoff 49, the C++ scan's hosted x86-64 median difference was minus 1.320 ms, with bootstrap endpoints minus 1.333 and minus 1.301 ms. The hosted AArch64 median was minus 0.937 ms, with endpoints minus 1.030 and minus 0.884 ms. The C++ grouping medians were minus 1.337 and minus 0.808 ms. The Rust scan medians were minus 0.995 and minus 0.710 ms. The Rust grouping medians were minus 0.620 and minus 0.511 ms. In each of these reported large-table cases the column view was faster at the paired median on the tested host. This does not compare absolute processor speeds, and does not isolate the effects of cache, code generation, operating system or virtual machine.

[GitHub Actions execution and artifacts](https://github.com/AItoBit/programming-ai-cryptography-books/actions/runs/53155643490) records the exact hosted native workflow. The additional local x86-64 observations are preserved separately because they used a different compiler and SQLite version.

# Reproduce and try to refute the result

Compile each native program with the flags recorded by the harness, run both queries and preserve the machine, compiler and SQLite versions. Keep page cache policy, processor affinity and frequency controls explicit if they can be set. The published runner observations are from shared instances without performance counters. They represent actual execution on the reported architecture, with compiler versions and instance models potentially contributing to platform differences.

A follow-up experiment can ask whether increasing the number of unused fields widens the paired row-minus-column gap only when the rows exceed a cache level. Use the same keys, values and thresholds, record occupancy, verify results before judging performance, and vary just the number of unused fields. Retain all paired observations and, when available, directly measure cache-line traffic. A flat or reversed trend at already controlled larger footprints refutes a simple unconditional width prediction. Counts and measured elapsed time are insufficient to assign causality to a cache level.

# Primary references

[SQLite EXPLAIN QUERY PLAN](https://www.sqlite.org/eqp.html) documents scans and temporary grouping structures. [C++ working draft, steady clocks](https://eel.is/c++draft/time.clock.steady) specifies the native clock contract. [Rust Instant documentation](https://doc.rust-lang.org/std/time/struct.Instant.html) describes the monotonic clock abstraction. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proof language.

