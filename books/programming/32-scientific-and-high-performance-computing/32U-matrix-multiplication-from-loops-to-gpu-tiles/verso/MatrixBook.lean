set_option doc.verso true

/-!
# A product you can check by hand

A matrix product often sits between a program and its answer. A small
classifier, for example, assigns a score to each observation by multiplying
its features by a column of weights. If you process two observations at
once, put them in two rows. If you want two scores per observation, put
each set of weights in a different column. The output then has one row
per observation and one column per score.

You need only Python 3.10 or later, lists, and for-loops for this chapter.
We will compute an exact integer product before considering floating-point
arithmetic or parallel execution.

**Read a cell as a dot product**

Let A have m rows and k columns, and let B have k rows and n columns.
The product C has m rows and n columns. To get cell C\[i,j\], take row i
from A and column j from B. Multiply their entries in matching positions
and add the results. The shared dimension k counts the terms in this
sum. A mismatch along that dimension makes the product undefined.

For A = \[\[1, 2, 3\], \[4, 5, 6\]\] and B = \[\[7, 8\], \[9, 10\], \[11, 12\]\],
the first cell is 1 × 7 + 2 × 9 + 3 × 11 = 58. For the cell immediately
to its right, keep the row and change the column. The result is
1 × 8 + 2 × 10 + 3 × 12 = 64. The second row gives 139 and 154.

**Split the work into tiles**

Imagine processing at most two terms at a time. The shared index range
\[0, 3) splits into \[0, 2) and \[2, 3). The first tile contributes 25 to
the top-left cell. The second contributes 33. A loop that considers only
full tiles produces a plausible number, 25, while silently dropping the
last contribution.

The companion implementation groups the row and column axes as well.
On each axis it clips the tile's exclusive endpoint to the actual
dimension. With tile width t and a dimension of size d, the intervals
start at 0, t, 2t, and so on while the start remains below d. Each ends
at the smaller of its start plus t and d. Every valid index belongs to
exactly one interval because consecutive intervals meet at their
endpoints and the right endpoint is excluded.

This partition gives a correctness argument. For each output cell, its
row and column select exactly one pair of outer intervals. The inner
intervals then visit every shared index exactly once. The update adds
the corresponding product to a cell initialized to zero. After all
inner intervals, that cell contains the defining sum. This argument
uses exact arithmetic. A later chapter will explain why grouping and
reordering floating-point additions need a different comparison.

Both algorithms perform m × n × k multiplications. Tiling changes the
order of visits and leaves the arithmetic count unchanged. Python list
overhead can dominate any locality benefit in this version. A blocked
loop is useful here because it exposes the index boundaries we will
later map to an accelerator.

**Exercises and worked solutions**

**1. Recover the missing term**

Compute the contribution a full-tiles-only loop drops for row \[1, 2, 3\]
and column \[7, 9, 11\] at width two. Implement the calculation.

The largest processed prefix has length floor(3/2) × 2 = 2.
Subtract the prefix sum from the full dot product. The difference is
58 − 25 = 33. See `missing_term` and its executable test.

```
assert missing_term([1, 2, 3], [7, 9, 11], 2) == 33
```

**2. Multiply when the tile is larger than the matrix**

Multiply the two matrices below at tile width eight. Predict the shape
and verify all entries.

The result has two rows and three columns. The first output row is the
first row of B minus twice its second row. The second is three times
the second row of B. Each axis uses one clipped interval.

```
a = [[1, -2], [0, 3]]
b = [[4, 1, 0], [2, -1, 5]]
assert blocked(a, b, 8) == [[0, 3, -10], [6, -3, 15]]
```

**3. Write an independent comparison**

Check every shape with m, k and n independently ranging from one to five
at widths 1, 2, 3 and 8. Include negative inputs.

The reference in `code/matrix.py` computes the entire dot product for
each cell before moving on. It has no tile boundaries and can therefore
catch errors in the blocked loop's endpoint arithmetic. The test suite
uses a fixed seed and labels each failed case with its shape and width.
That produces 500 reproducible comparisons. Run the complete solution
from the book directory with the following command.

```
python3 -m unittest discover -s code -v
```

The next chapter will represent the same matrices as flat arrays. That
representation will let us distinguish the number of operations from
the addresses those operations visit.

# A matrix in one buffer

In Chapter 1 we used a list of rows. That representation was convenient for
checking the arithmetic. In C++ we can use a single vector to place every row
immediately after the one before it. This lets us predict which changes in
the loop order will produce consecutive memory accesses. The same idea will
later help us decide what neighboring GPU threads should load.

**From coordinates to addresses**

Suppose a matrix has n columns. Before row i there are exactly i complete
rows, each containing n entries. Skip those i × n entries and move j more
places to reach column j. The result is the element offset i × n + j. The
stride between corresponding entries in adjacent rows is n elements. To
express it in bytes, multiply by the size of one element.

For a two-by-four matrix filled in row order with the integers 7 through 14,
the entry at row 1, column 2 is at offset 6 and has value 13. If you
accidentally multiply the row index by the height, you obtain offset 4 and
read 11. Both addresses are inside the buffer. This is why a test that
checks only bounds cannot catch every indexing mistake.

A product of an m-by-k matrix A and a k-by-n matrix B involves three
separate strides. For the update of cell (i,j) using shared index p, A uses
i × k + p, B uses p × n + j, and C uses i × n + j. These offsets refer to
different buffers. In a square example a swapped stride can appear to
work, so use rectangular inputs to expose the error.

**Change what the innermost loop walks over**

When p varies fastest, A traverses one row and B traverses one column.
Consecutive B accesses are n elements apart. Now move j into the innermost
loop. A stays fixed while B walks across a row and C walks across the
output row. The lab stores the fixed A entry in a local variable so that
the reuse is visible directly in the code.

The order of operations across cells has changed. Within each cell p is
still visited in ascending order, including across partial tiles. This gives
the same result for our bounded integers. The lab uses signed 64-bit
integers and requires the caller to keep each product and partial sum in
range. The small inputs used here satisfy that requirement. Arbitrary
inputs could violate it even if the final sum fits.

Consecutive offsets are an access pattern, not a measurement. Cache
capacity, tile shape, compiler decisions and data type affect elapsed
time. The lab tests arithmetic and indexing before introducing a benchmark.

**Endpoints without overflow**

The natural exclusive endpoint of a tile is the smaller of the dimension
and the tile start plus the width. In machine arithmetic the addition
could overflow before the minimum is taken. Instead, compute the number
of elements left in the dimension, take the smaller of that number and
the width, and add that clipped length to the start. The sum is at most
the dimension. Advancing to that endpoint ensures progress for every
positive width. The lab rejects zero before entering the loop.

**Exercises and worked solutions**

**2.1 Detect a wrong stride**

Store the two-by-four example in a vector. Predict the offset and value
at (1,2), then check them. The solution is `check_stride` in
`code/flat.cpp`. Multiplying the row index by four skips exactly one
row, then adding two gives offset six. Reading the vector yields 13.

**2.2 Verify a loop interchange**

Write an i-j-p reference and compare it with the blocked i-p-j code
for every shape with each dimension between one and five. Try widths
one, two, three and eight. The solution `compare_shapes` creates
values on both sides of zero and computes the reference without tile
endpoints. The four widths include one greater than every tested
dimension, so the reference checks clipped row, column and shared axes.

**2.3 Stress the tile endpoint**

Use the largest value of `std::size_t` as the width and multiply the
two matrices from Chapter 1. Also check that zero width raises an
exception. The solution `check_oversized_tile` expects the full
two-by-two result in row order. Each clipped first tile spans its entire
axis, so there is one tile on each axis and all six input entries in
each matrix remain addressable.

Run all three solutions from the volume directory.

```
g++ -std=c++17 -O2 -Wall -Wextra -pedantic code/flat.cpp -o /tmp/32u-flat
/tmp/32u-flat
```

The next step is to assign output cells to GPU threads and make the
synchronization and boundary rules explicit before timing any kernel.

# One output cell per GPU thread

The CPU code updates a small rectangle of output cells before moving to the
next one. On a GPU we can give that rectangle to a group of threads called
a block. Each thread owns one output cell and accumulates it from several
pairs of input tiles. The threads load those tiles together so that each
loaded value can contribute to several cells.

**From a block coordinate to a matrix coordinate**

For tile width T, use T threads along each dimension of a block. The x
coordinate moves across columns and the y coordinate moves across rows.
Block (bx, by) starts at row by × T and column bx × T. A thread with local
coordinates (x, y) owns the cell at row by × T + y and column bx × T + x.
Each valid cell has exactly one owner, given by division and remainder
along each axis.

The grid has ceiling(n/T) columns of blocks and ceiling(m/T) rows of blocks.
For a 17-by-21 output with width 16, four blocks cover 32 rows and 32
columns. The bottom-right block owns row 16 and columns 16 through 20.
The extra threads still participate in cooperative loads and synchronization.

**Keep three bounds separate**

At shared-axis offset s, thread (x, y) loads A at (row, s + x) and B at
(s + y, column). The two loads have different valid rectangles. A needs
row below m and s + x below k. B needs s + y below k and column below n.
For either load, write zero to the shared slot when its coordinate is
outside the input. Test the output's row and column only at the final store.

Take m = 17, k = 19, n = 21 and T = 16. In the last shared tile, s is 16.
Only lanes 0 through 2 represent real shared-axis terms. The other lanes
write zero. A thread at local row 8 in the bottom block cannot store a
valid output and cannot read its assigned row from A. It can still load
from B in earlier shared tiles. Another thread in its block may need
that value. Returning early on the output bounds would skip such work.

**Establish the two synchronization points**

Each block shares two arrays. After all threads have written their assigned
slots, a block barrier lets threads safely read slots filled by their
neighbors. Then each thread adds the dot product of one shared row and
one shared column to its private sum. A second barrier prevents threads
that finish early from replacing slots needed by threads still reading
the current tile. Every thread in the block reaches both barriers on
every iteration.

For a valid output cell, each shared tile contributes T terms. The valid
terms coincide with a consecutive part of the ordinary dot product, and
each padded term is zero. As the shared offset advances by T, every term
of the original product appears once. Integer arithmetic lets the lab
compare results exactly for its bounded inputs. The CUDA guide and source
notes document the block barrier and the role of shared memory.

**Exercises and worked solutions**

**3.1 Size a rectangular grid**

Find the grid for a 17-by-21 output and tile width 16. Find which cells
the last block may store. The solution is two blocks on each axis. The
last block starts at (16, 16), and its valid stores are (16, 16) through
(16, 20). The executable ceiling checks are in the host lab.

**3.2 Make one padding error observable**

Load positions two and three from a row containing 7, 9 and 11. With
zero-based positions, the first read returns 11. The second must return
zero before computing an address to dereference. The host lab checks
both cases using the same loader as the CUDA kernel.

**3.3 Compare a full tile with three partial axes**

Find two shapes that exercise all three bounds separately. Use
(16, 16, 16) for an aligned product and (17, 19, 21) to exercise all
three edges. The CUDA runner checks both against a direct CPU product.
The host simulation expands the phases into sequential loops and checks
729 positive shapes at width four. It can expose address and padding
errors. The CUDA runtime is needed to test the actual block execution.

```
g++ -std=c++17 -O2 -Wall -Wextra code/tile_host.cpp -o /tmp/tile-host
/tmp/tile-host
nvcc -std=c++17 -arch=sm_80 code/tiled.cu -o /tmp/tiled
/tmp/tiled
```

Run the commands from the volume directory. The example architecture
flag targets compute capability 8.0. Choose a supported target matching
your GPU when needed. Compare results before collecting timings. A kernel
that produces a wrong answer has no useful throughput for this task.

# Measure the kernels fairly

The tiled kernel gives each block a chance to reuse input values. We
can count the loads requested by its loops before running the program.
To find out whether that translates into a faster kernel, measure it
against a direct GPU implementation on the same inputs. Both must first
produce the same result as the CPU reference.

**Count loads before interpreting timings**

The direct CUDA kernel assigns one output cell to each thread. A valid
thread loads two values per shared-axis step, so the kernel requests
2 × m × k × n input-element loads. The tiled kernel loads each valid
A element once per column of blocks and each valid B element once per
row of blocks. This gives m × k × ceil(n/T) plus k × n × ceil(m/T)
input-element loads, where T is the tile width. Invalid coordinates
produce a zero without reading global memory.

For a single full tile of width 16 with m = k = n = 16, the direct
count is 8,192 and the tiled count is 512. For (m, k, n) = (17, 19, 21),
there are two rows and two columns of output blocks. The counts are
13,566 and 1,444. These are counts from the source algorithm. Cache
hits, compiler optimizations and memory transactions determine the
actual bytes transferred. Barriers and work on padded lanes also have
a cost, so a load-count ratio gives no timing guarantee.

**Put a start and stop event around the same work**

The program runs the five correctness shapes with both kernels. It
fills the output with a sentinel before each check, so a missing write
cannot inherit an earlier result. For the timing shape (513, 257, 385),
it checks both kernels again, then launches each several times and
synchronizes before gathering samples. Both use 16-by-16 blocks and the
same inputs. Allocation, copies and the CPU reference run before timing.

A CUDA event records its timestamp when the stream reaches it. The
program records a start event, enqueues twenty launches in that same
stream and records a stop event. It waits for the stop event before
reading the interval. Dividing by twenty reports an average launch
duration inside that batch, including any idle gaps in the interval.
Timing a host launch call by itself would mainly measure the work of
submitting it. The CUDA Programming Guide explains stream event timing.

Collect seven batches per kernel and alternate the order so one kernel
does not always run first. Record the device and driver and runtime
versions along with the source revision and architecture flag. Report
the median and the range for each kernel. If the range is wide, repeat
the experiment and inspect other GPU activity or clock variation.
Compute the ratio as the naive median divided by the tiled median.

**Exercises and worked solutions**

**4.1 Predict the effect of partial output tiles**

Use the formulas above for (17, 19, 21) with width 16. The solution
in the Python lab uses integer ceiling division to find two blocks
along each output axis. The tiled count is twice 17 × 19 plus twice
19 × 21, which gives 1,444. The direct count is twice 17 × 19 × 21,
which gives 13,566. The test also checks an aligned case.

**4.2 Interpret a set of batch averages**

Use synthetic naive samples from 10 through 16 and tiled samples
from 5 through 11. The middle values are 13 and 8, so the ratio is
1.625. Neither value came from CUDA measurements. The Python unit test
builds the input and checks the median and endpoints. Its parser rejects
incomplete tables, duplicate sample indices and invalid durations.

**4.3 Compare two compiled CUDA kernels**

Build the program and run it first without timing to isolate errors in
the correctness checks. Then capture the timing output and pass it to
the Python analyzer. The solution in the CUDA lab checks every output
cell before recording the first event. The Python solution reports
the median ratio and both ranges. If execution fails before the CSV
header, diagnose the runtime error first. There is no sample to report.

```
nvcc -std=c++17 -O2 -arch=sm_80 code/tiled.cu -o /tmp/tiled
/tmp/tiled
/tmp/tiled --benchmark > /tmp/32u-timing.txt
python3 code/timing.py /tmp/32u-timing.txt
python3 -m unittest discover -s code -v
```

Use a supported architecture flag for your GPU and preserve that flag
with the raw log. This experiment compares two teaching kernels with
bounded integer inputs. It makes no claim about floating-point accuracy,
tensor-core performance or the speed of a production library.

# Verify before publishing a result

A successful build tells you that the compiler produced a program. A
successful correctness run tells you what happened on one device for a
set of inputs. A benchmark adds a claim about performance under the
conditions recorded in the run. Keep these observations in separate
logs so another reader can tell where a result came from.

**Choose cases that exercise the boundaries**

A one-by-one result with a shared dimension of one uses only one
input value from each matrix. An aligned 16-by-16 product exercises
a full block. The case with m = 17, k = 19 and n = 21 leaves a partial
tile on every axis. The 35-by-2 output has three rows of blocks and
only one column of blocks. Together these cases distinguish output
bounds, input bounds and the number of shared-axis stages. The
2-by-2 introductory product uses width two and needs two stages.

The trusted oracle computes each result cell by walking the shared
dimension directly on the CPU. The two kernels each start with a
sentinel in the output buffer. If a thread fails to store a result,
the comparison sees the sentinel even when the missing result
would have been zero. Padding must also preserve valid results.
An invalid load may affect a valid cell if its value enters a
shared tile, so checking only for a successful launch tells us
very little about the computed matrix.

**Read failures in the order they occur**

A compiler diagnostic points to the toolchain setup or the source.
A runtime failure at the first allocation occurs before the program
can observe a kernel result. After a launch, the call that checks
the launch status may report an invalid configuration. The later
synchronization can report an execution error. Finally a mismatch
between a downloaded cell and the reference tells us the execution
completed but computed or stored a different value.

Compute Sanitizer can run additional checks on the correctness suite.
Memcheck reports invalid or misaligned memory accesses. Synccheck
checks use of synchronization operations. Racecheck reports hazards
in shared memory. These checks answer different questions, and none
proves correctness for all input sizes. Run them on the small cases
before benchmarking. Tool instrumentation can change timings, so the
benchmark runs separately.

**Exercises and worked solutions**

**5.1 Keep the first failing stage**

Run the validation driver on a machine with the CUDA compiler but no
compatible NVIDIA driver. Predict which log first records a failing
operation. The solution compiles first, then runs the correctness
suite. If device allocation fails, its diagnostic appears in
correctness.log. The driver exits with a failure and does not invoke
the timing parser. Inspect compile.log to distinguish that outcome
from a build failure. On a configured machine, repeat the same command
in a fresh directory and compare the log sequence.

**5.2 Check the shared-memory synchronization**

Repeat the verified run under Compute Sanitizer by adding its path
with the sanitizer option. Read memcheck.log before synccheck.log and
racecheck.log. The solution uses a nonzero sanitizer exit code so a
reported error stops the pipeline. For a clean run the three logs
cover memory accesses, barrier use and shared-memory hazards.
Performance evidence comes from the separate benchmark.log.

**5.3 Report a reproducible comparison**

Use the recorded architecture and compiler version, and save the
benchmark log with the device model, driver API version, and runtime
version. The solution stores the raw samples and uses the Chapter 4
analyzer to produce summary.log. Quote the median and the range from
that summary and retain the raw log with the source revision. If any
stage fails, report that stage and omit the performance comparison.

```
python3 code/validate_gpu.py /tmp/32u-run --arch sm_80
python3 code/validate_gpu.py /tmp/32u-sanitized --arch sm_80 \
    --sanitizer compute-sanitizer
```

Replace the example architecture with the target for your GPU. Both
directories must be new so that a failed run cannot pick up artifacts
from an earlier attempt. Compute Sanitizer and the compiler should
come from the same toolkit. The first command needs only the compiler
and a working GPU runtime.
-/
