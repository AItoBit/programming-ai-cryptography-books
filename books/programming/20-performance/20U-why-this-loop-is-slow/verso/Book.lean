import VersoManual
open Verso.Genre Manual

#doc (Manual) "Why This Loop Is Slow" =>
%%%
authors := ["AItoBit"]
%%%

# Account for the order of the same work

Two programmers sum every cell of the same matrix. Both loops do the same number of integer additions, compile with the same flags and compute the same answer. One may still take much longer. A row-major byte layout puts adjacent columns next to one another. Traversing rows first therefore presents the machine with contiguous addresses. Traversing columns first steps over most of a row on every iteration of the inner loop. Blocking can restore short contiguous runs while changing when a row is revisited.

The first objective is to show that the three measurements refer to the same result. The second is to obtain a timing comparison whose workload and start and end conditions can be reconstructed. The third is to decide how far address order explains the measurements. The answer is specific to the machine, workload and compiler. We will collect evidence about the order of execution, observe the times and leave the exact hardware mechanism as a question when there are no events to identify it.

The project uses C for the measured kernels and Python for independent checks and plots. Lean provides proofs of order-independent exact sums and preservation of a full rectangular slice at tile boundaries. Familiarity with nested loops, arrays and medians is enough to start. Readers interested in performance counters can follow the experimental design section to decide which measurement to add.

# Work through a small matrix

Lay out two rows of three entries with values zero, one, two, then three, four, five. The linear offset of entry at row i and column j is the product of i and the column count, plus j. With indices starting at zero, row-first traversal reads offsets zero, one, two, three, four, five. The column-first offsets are zero, three, one, four, two, five. Counting elements in a cache line is independent of those offsets until we specify an element width and line size. The order already tells us that adjacent visits differ by one in the first traversal and usually by three in the second.

The third order groups elements into tiles. For tile width two in the hand example, the left tile contains the first two columns from both rows. Its offsets are zero, one, three, four, with sum eight. The edge tile contains offsets two and five, with sum seven. The arrays use one layout throughout, and the tile describes a loop order rather than a second allocation or an alternate memory layout. The total fifteen occurs in every traversal. Changing the tiled loop to ignore the final one-column tile gives eight and exposes the last-tile bug.

The implementation clips each tile by the remaining rows and columns. For a matrix with 33 rows and 35 columns and width 32, there are two row groups and two column groups. The last tile has one row and three columns. A fixed-width iteration that failed to clip could read out of bounds, and a fixed-width iteration that dropped partial tiles could ignore real entries. We test this shape in a build with undefined-behavior and bounds sanitizers and check its result against the arithmetic oracle.

# Write a contract for the checksum

Inputs are an explicitly allocated rectangular array of unsigned 32-bit cells and dimensions one through 4096. The C program fills the cell at each linear offset with that offset modulo 97. The output is an exact unsigned 64-bit sum. At the maximum matrix size the sum is bounded by the number of cells times 96 and fits in 64 bits. The dimensions make offset arithmetic and the byte-size calculation safe on the Linux host used here. Bad dimensions are rejected before allocation. Allocation and initialization happen once per shape, before any timed traversal.

The oracle does not sum the matrix with a fourth loop in each timed interval. The residue sequence repeats every 97 elements. Let q be the count divided by 97 and r its remainder. Each complete group sums to the sum of zero through 96, which is 4656. The final group sums to r times r minus one divided by two. Thus the expected checksum is 4656 times q plus that final group. The Python code computes the complete and partial sums independently via short ranges. For the small edge cases it also enumerates individual values. C compares its untimed warm-ups and every timed result to the formula before producing a sample.

For a controlled failure, reason about the hand example where the edge tile is removed. The result changes from fifteen to eight. A single sum nevertheless has collisions. In a larger matrix dropping a zero or exchanging values at two coordinates can keep the sum. Consequently agreement of checksums is useful implementation evidence for this specific benchmark and cannot serve as a general proof that a memory access trace visits each coordinate once. In the mathematical model the stronger argument assigns every valid coordinate to the unique rectangular segments picked by row and column boundaries.

# Show why every traversal can give the same sum

First prove that the sum of a list followed by a second list equals the sum of the two individual sums. Induction on the first list reduces the head step to associativity. This is `Traversal.total_append` in [the Lean library](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20U-why-this-loop-is-slow/lean/Traversal.lean). It extends to a row cut with `row_segment`. The list before the cut and the list after the cut concatenate back to the original. This lemma applies even when the requested width is larger than the remainder.

For column-first order, split each row into its first value and the rest. Empty rows contribute no first value. Summing over the values of all heads and adding the sum of all tails equals the sum over complete rows. Induct on the list of rows. A nonempty head row has one first value and one tail. Associativity and commutativity rearrange its contribution together with the induction hypothesis. An empty head row adds zero on both sides. The statement is `column_split` and supports reasoning about all columns, including the small rectangular cases.

Next prove `column_order` by induction on a column bound n. The named premise `bounded` requires every row length to be at most n. At zero, each row is empty and the result is zero. For a successor bound, the tails have lengths at most the predecessor. Apply the induction hypothesis to the tails and combine the sums using `column_split`. This argument exposes the consequence of using too small a column bound. The concrete Lean example `truncated_example` shows that omitting the third column changes the result in the hand matrix.

For blocking, first use `row_group` to split the list of rows at any row boundary. Then apply `column_segment` to cut every row in one group at the same column boundary, so that the sums of the left and right parts add to the group sum. Iterate cuts over the remaining groups until they are empty. A positive block width makes the remaining row range or column range shorter whenever it is nonempty. The two lemmas justify each cut and also allow the final narrower segment. Associative and commutative addition allows the resulting tile contributions to be combined in traversal order. The C implementation expresses the same partitions via clipped loop endpoints. Its index arithmetic and compiler behavior are checked on the actual executable separately from these list equations.

All orders take work proportional to the number of matrix cells and use a constant number of loop counters and accumulators in C. The blocked traversal executes additional loop control proportional to the number of tiles and row fragments. Those control operations can plausibly make it slower on small inputs, where contiguous reuse has little opportunity to help. Asymptotic equality does not predict equal run times or even which method wins. The order of addresses and the cost per visit are central to the experiment.

# Connect linear offsets to possible hardware behavior

In row-major order, a unit-stride traversal can use each fetched line across multiple consecutive loads. The compiler can often keep several neighboring additions in flight or vectorize across the inner loop. At column stride four times the column count, consecutive accesses can fall on different pages. An earlier line can be useful again at the next column, but the delay before that revisit is an entire pass through the rows. Some of those lines or translations may have been evicted. A tiled loop keeps a set of rows and columns active together and performs shorter contiguous runs before moving to the next region.

The physical claim should be conditional. Cache mapping, line fills, translation lookaside buffers, prefetch, instruction throughput and vectorization can each change the cost. On a machine with a power-of-two mapping, a stride that is itself a power of two can stress associativity. Changing the width by one column changes the stride by four bytes. Comparing 1024 columns with 1025 is therefore a useful perturbation but not a clean measurement of cache sets. It also changes alignment, the number of cells, and potentially the compiler's handling of loop remainders.

We record elapsed time and working-set size. We do not record cache misses, retired vector instructions or TLB events. The proposed locality explanation predicts differences at particular stride patterns or sizes. A next experiment could hold logical shape fixed and add padding to the physical leading dimension, then measure cache and translation events alongside time. If the timing changed while the events associated with the hypothesized mechanism did not, that mechanism would require revisiting. Distinguish a prediction that suggests a test from a measurement that establishes its outcome.

# Benchmark reproducibly

Run `bash code/check.sh` from the volume directory on Linux with GCC and Python with Matplotlib available. The C binary is built as C11 with `-O3`, warnings and a 32-cell tile width. A second build changes the tile width to two to check the hand calculation. A separate sanitizer build uses the irregular 33 by 35 rectangle. The Python executable rejects invalid input cases, reads the recorded shapes and independently verifies each timed result and trial order. The full samples, summaries, compiler version and CPU configuration accompany the [source tree](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20U-why-this-loop-is-slow/README.md).

Time begins immediately before a traversal and ends immediately afterward. We use the monotonic POSIX clock. The C code uses a compiler barrier at the timing boundary to keep the memory walk in the interval. Memory allocation, initialization, output formatting, compilation, checksum verification and plot generation are outside the measured traversal. Each shape has a checked warm-up for each method followed by nine trials of each method. The position of a method rotates across trials so each method has the same count of first, middle and last positions. These are repeated observations on one live system, not independent machine replications.

The initial prediction is that column-first traversal usually loses to row-first once the working set no longer fits comfortably in the relevant cache, and that tiling helps the strided alternative for a sufficiently large matrix. A result in which column-first wins on a large matrix would refute the first prediction for that input. Row-first is an essential comparator because contiguity is already available without tiles. A smaller elapsed time for row-first than blocked is compatible with blocking helping compared with column-first.

The [plot](https://aitobit.github.io/programming-ai-cryptography-books/books/programming/20-performance/20U-why-this-loop-is-slow/evidence/traversal.png) uses log scales for working set and elapsed microseconds, with the median of nine and a band from the observed minimum to maximum. On the log axes, equal vertical distances represent ratios. The plot orders by bytes; similarly sized shapes can still behave differently because the row stride differs. The band is a descriptive range, and it is not a population confidence interval. Short loops may show a substantial fraction of timer and call overhead. Full observations are in [samples.csv](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20U-why-this-loop-is-slow/evidence/samples.csv) and per-shape summaries in [summary.csv](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/20-performance/20U-why-this-loop-is-slow/evidence/summary.csv).

For 16 by 16, the median and observed range were row 0.050 µs (range 0.040–0.170 µs), column 0.090 µs (range 0.080–0.120 µs), blocked 0.050 µs (range 0.040–0.070 µs).

For 1024 by 1024, the median and observed range were row 102.774 µs (range 101.853–110.456 µs), column 5657.661 µs (range 5601.176–5726.364 µs), blocked 101.963 µs (range 101.543–110.777 µs).

For 1024 by 1025, the median and observed range were row 103.806 µs (range 103.636–104.046 µs), column 432.119 µs (range 427.042–450.157 µs), blocked 105.408 µs (range 105.078–106.650 µs).

For 4096 by 4096, the median and observed range were row 2181.347 µs (range 2143.460–2203.801 µs), column 114251.663 µs (range 111501.441–119350.123 µs), blocked 3507.530 µs (range 3302.492–3997.476 µs).

Use these values to decide what to investigate next. A single hot repeated pass can have less first-touch and paging cost than an application that streams cold matrices. Testing a large cold input after a different workload changes the protocol and should have its own table. Use paired samples ordered by trial or run, retain overlapping ranges and avoid relying solely on the fastest sample. Matching checksum, dimensions and measurement exclusions across changes is what makes the comparison interpretable.

# Exercises

Trace each traversal of the two by three matrix with entries zero through five and compute its checksum. Then calculate both tile sums at width two. Explain how the clipped bound changes the second tile.

Use the 33 by 35 shape at width 32. Give the tile extents for the lower right corner, and describe what happens if the program processes only complete tiles. Locate the file that demonstrates the executable check for this case.

Compare results for shapes 1024 by 1024 and 1024 by 1025. Explain what attribute of address order changes besides the working-set size. Form a testable explanation for a large observed difference and identify one missing measurement that could falsify it.

# Worked solutions

For two by three the row-first offsets are zero, one, two, three, four, five. The column-first offsets are zero, three, one, four, two, five. The tile order is zero, one, three, four, two, five. The first block sums to eight and the second to seven. The Lean examples `rectangular_example` and `partial_tile_example` compute these sums in exact arithmetic. The C solution builds the same traversal with width two, and the Python lab confirms the checksum fifteen from its 27 output rows. The protocol script also checks the tiny matrix with the default tile width.

The lower right 33 by 35 tile covers row 32 and columns 32 through 34, or exactly three cells. With only full tiles, the entire edge strips would be discarded and the first tile would be the only processed block. The row and column partition lemmas include the remainder. The proof of `truncated_example` shows a checked failure when the column bound is too small. For executable evidence, the sanitizer result in `evidence/ubsan.csv` covers the irregular shape and the Python suite checks its checksum against a separately enumerated value.

The column-first stride is 4096 bytes at width 1024 and 4100 bytes at width 1025. One hypothesis is that the change redistributes addresses among cache sets or changes the pattern of page translations. To test it, keep the logical extent fixed and add one physical padding cell per row, then collect translation or cache events under the same protocol. A similar timing change with unchanged candidate events would argue against the proposed mechanism. The Lean theorems justify checksums for both logical shapes. The C runs and the Python table are the worked empirical answer for the sizes in this edition. They do not isolate an individual hardware counter.

# References

The Open Group, [POSIX.1-2024 clock operations](https://pubs.opengroup.org/onlinepubs/9799919799/functions/clock_gettime.html), defines the clock interface used for elapsed time. Intel, [Software Developer’s Manual](https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html), documents architectural behavior and tools for characterizing memory performance. Use the recorded runner description to interpret the platform results.

R. Clint Whaley and Antoine Petitet, [ATLAS developer notes on Level 3 BLAS](https://www.netlib.org/atlas/developer/atlas_contrib/node10.html), describe reusable blocked access ideas for a different computation. The current experiment measures simple sums and does not infer general matrix multiplication performance. The [Lean 4.19 reference](https://lean-lang.org/doc/reference/4.19.0/) describes the version used to compile the proof library.
