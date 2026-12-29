import VersoManual

open Verso.Genre Manual

#doc (Manual) "Matrix Multiplication from Loops to GPU Tiles" =>
%%%
authors := ["AItoBit"]
%%%

Five projects in scientific computing. Start with a missing product, measure reuse on a GPU, then test what survives a change in grid, precision, device or communication schedule. Includes fifteen worked exercises and executable Lean checks.

# What did the tile save?
%%%
tag := "part-01"
%%%

On the Intel UHD GPU, one matrix product took 4.554 ms with a direct kernel and 2.049 ms with a tiled kernel. Both returned the same 197,505 integers. The speedup was 2.222 by the ratio of medians. Why did a much larger reduction in source reads buy only that much time?

## Five experiments in order

```
Study | Change one design choice | Keep fixed
32U | Reuse a tile across lanes | Every output integer
32M | Split the heat grid by rows | Final physical time
32D | Refine with higher precision | Original linear system
32P | Move a stencil and a sum | Input bytes and order
32F | Send deeper halos less often | True residual target
```

Each question needs a different test. Matrix multiplication here admits exact comparison. The heat solver has discretization error even in exact arithmetic. In the linear solve a small residual can coexist with an unacceptable answer. In the reduction every implementation can agree on the same wrong signal.

## What ran

The [experiment archive](https://github.com/AItoBit/programming-ai-cryptography-books/tree/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles) records one Windows 11 host with an Intel Core i3-N305, 8 GiB of RAM and integrated graphics. The measured GPU kernels use OpenCL. CUDA C++ produced device and host compilation artifacts. Native CUDA execution and NVIDIA diagnostics remain open. The two virtual MPI machines share this host. The larger runs in the last study are calculations under stated assumptions.

Read each result with its measurement boundary. Kernel events, a whole operation including copies, and a solve through convergence answer different questions.

# 32U   The term at the end of a row
%%%
tag := "part-02"
%%%

Take a matrix A with m rows and k columns, and B with k rows and n columns. The cell in row i and column j is the sum of k products, pairing A's row i with B's column j. Use zero-based indices throughout.

```
A = [ 1  2  3 ]     B = [  7   8 ]     C = [  58   64 ]
    [ 4  5  6 ]         [  9  10 ]         [ 139  154 ]
                        [ 11  12 ]
```

## Exercise 1.1 · Find the missing 33

A program processes only complete pairs. Its first cell is 25. Which loop lost data? The row and column are correct. One inner block supplies 1 times 7 plus 2 times 9. The next block contains just 3 times 11. Dropping it changes 58 to 25. A square example with even k would conceal the error.

## Repair the loop

Visit every starting point below k. Stop each block at the smaller of k and its nominal endpoint. Keep the running cell outside that block loop. For the example, start at zero, then two. Both spans together cover exactly the indices zero through two.

```
total = 0
for start in range(0, k, width):
    for p in range(start, min(start + width, k)):
        total += a[i][p] * b[p][j]
```

The [Python implementation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/matrix.py) blocks the other two axes as well. Their last blocks determine which cells exist. The last inner block determines which contributions each cell receives.

# 32U   Two ways to check every cell
%%%
tag := "part-03"
%%%

## Exercise 1.2 · A tile larger than the input

Use width eight and multiply the following two matrices. One block covers the output. It visits two rows, three columns and two inner indices. There are twelve real products.

```
A = [ 1 -2 ]     B = [ 4  1  0 ]      C = [ 0   3  -10 ]
    [ 0  3 ]         [ 2 -1  5 ]          [ 6  -3   15 ]
```

The zero at top left comes from cancellation. The negative entry at top right comes from multiplying minus two by five. Both are useful checks against unsigned arithmetic. All six entries pass in Python and in the [Lean calculation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Matrix.lean).

## Exercise 1.3 · Design an independent check

The reference forms each complete dot product with a single sum. The candidate clips three nested block intervals. A common bug in a shared endpoint helper could let two blocked implementations agree on the same truncated answer. The reference avoids that helper entirely.

The [test file](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/test_matrix.py) seeds Python's generator with 32 and draws integers from minus seven through seven. Let each of m, k and n vary independently from one through five. Test widths 1, 2, 3 and 8 on identical inputs. All 125 shapes times four widths passed. The suite also rejects empty, ragged and incompatible matrices and a zero tile.

A stronger statement is possible for the dot product itself. Split the first k terms into consecutive intervals and append zeros to the last interval. The original sum is unchanged. Section 20 shows where Lean checks that statement for arbitrary integer summands.

# 32U   Rows in contiguous memory
%%%
tag := "part-04"
%%%

Python's nested lists let us write a row and a column separately. The C++17 version stores one vector per matrix. An incorrect stride can silently select another valid element and pass a memory checker.

## Exercise 2.1 · Locate the value 13

Lay out the integers 7 through 14 in two rows of four. With zero-based indices, row one begins at offset four. Column two advances two more places. The value at offset six is 13. A stride of two would return 11. Use a rectangle whenever the distinction matters.

```
A(i,p)  ->  i*k + p
B(p,j)  ->  p*n + j
C(i,j)  ->  i*n + j
```

## Exercise 2.2 · Change the inner loop

The reference visits i, then j, then p. Advancing p reads down a column of B with stride n. Hold a single A value and advance j in the innermost loop instead. Adjacent iterations then touch neighbors in B and C. Initialize the output to zero before the first inner block.

```
for (auto p = kk; p < k_end; ++p) {
    const auto value = a[i*k+p];
    for (auto j = jj; j < j_end; ++j)
        result[i*n+j] += value * b[p*n+j];
}
```

For a fixed cell the products still arrive in increasing p order. The [independent C++ checks](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/flat.cpp) cover 500 combinations with signed periodic data. The comparison establishes equality on those inputs. Whether locality improves runtime requires a controlled measurement of its own.

# 32U   When the tile width is enormous
%%%
tag := "part-05"
%%%

## Exercise 2.3 · Prevent wraparound

Suppose an algorithm accepts every positive machine-sized width. A tempting endpoint is the minimum of the limit and start plus width. Unsigned addition can wrap before the minimum sees it. For instance, in eight-bit arithmetic 2 plus 255 becomes 1. A loop can then move backwards.

The [C++ solution](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/flat.cpp) first computes the remaining distance. It advances to the endpoint actually used.

```
while (i < n) {
    const auto end = i + std::min(tile, n - i);
    // Visit indices from i through end - 1.
    i = end;
}
```

Because i is below n, the remainder is positive. Because the width is positive, the smaller distance is at least one and at most n minus i. Adding it moves forward without exceeding n. This also proves termination on finite rows. The same reasoning works for the other axes.

## Three separate bounds

Before multiplying dimensions, reject zero columns and check that rows fit below the largest representable size divided by columns. Check the actual buffer lengths. Then establish a separate bound for signed products and partial sums. A valid allocation alone says nothing about signed overflow.

The [host run](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/evidence/cpu/host.log) accepted the maximum `size_t` width on the two-by-three example and rejected zero. It used GCC 16.2.0 with assertions enabled. Defining `NDEBUG` would disable the comparison assertions. The Lean lemma `endpoint_safe` proves both inequalities for natural numbers, which explains why the machine addition is safe once its inputs fit.

# 32U   The five writers in the corner
%%%
tag := "part-06"
%%%

## Exercise 3.1 · Draw the grid

Use m = 17, k = 19, n = 21 and width 16. Round the output width and height separately up to two blocks each. Four groups launch 1,024 lanes. The lower right group starts at row 16 and column 16. Its only legal row is 16 and its legal columns are 16 through 20. Exactly five lanes own stores there.

## Exercise 3.2 · Keep every lane active

A load from the row `[7,9,11]` at position two returns 11. At position three the [guarded load](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/tile.cuh) returns zero without dereferencing that position. The second inner tile has three real positions and thirteen zeros.

A lane without an output can still supply an input used by another lane. Let every lane write its two local entries, wait for the group, consume the current tile, then wait again before overwriting it. Only the final output store depends on output membership.

Why are those two barriers in the loop? Without the first, a consumer could see the previous tile. Without the second, a fast producer could replace a value a slower lane still needs.

The [host simulator](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/tile_host.cpp) separates loading, use and storage into distinct loops. It makes a useful indexing oracle. It does not exercise concurrent scheduling.

# 32U   Move the product onto a device
%%%
tag := "part-07"
%%%

## Exercise 3.3 · Test five geometries

The [CUDA kernels](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/tiled.cu) and the [OpenCL port](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/matmul.cpp) assign one output coordinate to each lane. The direct path reads two operands per inner step. The tiled path cooperatively fills two square local arrays. At width 16 they contain 512 signed 32-bit values, or 2,048 bytes per group.

```
m × k × n | Width | Cells | Defect exposed
2 × 3 × 2 | 2 | 4 | Missing last phase
1 × 1 × 1 | 16 | 1 | Missing padding
16 × 16 × 16 | 16 | 256 | Wrong full tile
17 × 19 × 21 | 16 | 357 | Three partial axes
35 × 7 × 2 | 16 | 70 | Swapped grid axes
```

In each CUDA phase, lanes x and y execute this sequence. The second barrier protects slower readers from the next phase's writes.

```
left[y][x] = load_or_zero(a, m, k, row, start + x);
right[y][x] = load_or_zero(b, k, n, start + y, column);
__syncthreads();
for (int p = 0; p < Width; ++p)
    sum += left[y][p] * right[p][x];
__syncthreads();
```

At flat position t set A to the remainder of t divided by 11 minus five. Set B to three minus the remainder of t divided by seven. Each product has magnitude at most 15. Even at k = 257 the sum of absolute values is bounded by 3,855. Exact equality is a reasonable demand.

The host model passed all 729 triples with dimensions one through nine at width four. The [GPU log](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/evidence/correctness.log) records both OpenCL kernels matching all 688 cells each, plus 197,505 cells each on the benchmark. The Intel result leaves CUDA validation open. Keep the same five inputs when repeating the experiment on NVIDIA hardware.

# 32U   From reads to elapsed time
%%%
tag := "part-08"
%%%

## Exercise 4.1 · Count only valid loads

A direct kernel reads two operands for each of k products in each output cell. The tiled kernel loads a particular A element once per output column block and a B element once per output row block. Ceiling division accounts for short blocks. Generated zeros add no valid input reads.

```
direct = 2*m*k*n
tiled  = m*k*ceil(n/w) + k*n*ceil(m/w)
```

For 17 by 19 by 21 at width 16 this gives 13,566 and 1,444. At 16 cubed it gives 8,192 and 512. For the full benchmark the [instrumented counts](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/evidence/bounds.log) are 101,517,570 and 6,561,210. The approximately 15.47-fold difference counts source loads. Caches can already serve repeated reads, and the tiled path adds local writes, barriers and padded arithmetic. No DRAM counters were collected.

## Exercise 4.2 · Challenge the statistic

Give the [parser](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/timing.py) seven direct times from 10 through 16 and seven tiled times from 5 through 11. The fourth sorted entries are 13 and 8. Their ratio is 1.625. The ranges must be 10 to 16 and 5 to 11. These are synthetic values.

Seven paired wins give useful evidence about one session. The 20 launches in each batch share the same buffers and queue. Treating them as 20 independent experiments would overstate the evidence. Repeat entire sessions with different starting orders to estimate session-to-session variability.

The [tests](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/test_timing.py) include a missing table, a repeated observation and a nonfinite value. The parser demands exactly one positive, finite duration per kernel and index. This prevents an incomplete collection from quietly changing the statistic. An unusually slow valid sample remains part of the result.

# 32U   Seven pairs on Intel graphics
%%%
tag := "part-09"
%%%

## Exercise 4.3 · Compare compiled kernels

The OpenCL run passed the checks in Section 10 before timing. Both paths multiplied the same 513 by 257 matrix by the same 257 by 385 matrix at width 16. Each had five verified warm-ups. Pair zero ran direct first. The first kernel then alternated by pair.

```
Pair | Direct ms | Tiled ms | First
0 | 4.564273 | 2.114089 | Direct
1 | 4.554328 | 2.098505 | Tiled
2 | 4.587294 | 2.002086 | Direct
3 | 4.800680 | 2.013036 | Tiled
4 | 4.237716 | 2.049497 | Direct
5 | 4.251372 | 1.984576 | Tiled
6 | 4.417826 | 2.155948 | Direct
```

Each entry spans the first start to the twentieth end in the profiling queue, divided by twenty. Gaps count. Transfers, compilation and checking are outside. The [280 events](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/evidence/events.csv) yield medians of 4.554328 and 2.049497 ms. Ranges were 4.237716 to 4.800680 and 1.984576 to 2.155948 ms.

The tiled port won all seven pairs in this session. Each batch's final output passed. An earlier overwritten error could escape that final comparison. No CUDA time was measured.

# 32U   Which checks must run first?
%%%
tag := "part-10"
%%%

## Exercise 5.1 · Preserve the first failure

The [CUDA driver](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/validate_gpu.py) creates a new directory, fingerprints its four inputs and records each stage. A failed process ends the sequence. Our [preflight record](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/evidence/nvidia/status.json) stops at the missing `nvcc` executable. A separate Clang 23.1.8 build using CUDA 12.9 headers produced PTX for `sm_80` and a Linux host object. Two static barriers appear in each tiled specialisation in the [PTX excerpt](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/evidence/cuda/ptx-excerpt.log). Neither compilation establishes what a device did.

The [failure tests](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/test_pipeline.py) simulate a failure at each of eleven stages and a mismatched replay. For a real CUDA failure, open the first failed log and retain the prior logs. Later stages carry no results.

## Exercise 5.2 · Diagnose the right hazard

Run [Compute Sanitizer](https://docs.nvidia.com/compute-sanitizer/ComputeSanitizer/) separately in memcheck, synccheck and racecheck modes. Review memory accesses, synchronization use and shared-memory hazards respectively. All three NVIDIA reports remain pending.

```
memcheck.log   -> inspect address, size, source line and thread
synccheck.log  -> inspect the barrier and divergent paths
racecheck.log  -> inspect conflicting accesses and their ordering
```

For Intel, a separate diagnostic build checked [guard regions and inputs](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/evidence/bounds.log), [barrier counts](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/evidence/barriers.log) and [writer counts](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/evidence/writers.log). All six geometries passed. On the 17 by 21 output each of 1,024 lanes visited four barriers and each of 357 outputs had one writer. The instrumented build can perturb scheduling. Matching counts cannot rule out every race, and a guard cannot detect every invalid read. The timed kernels ran without instrumentation.

# 32U   Rebuild the performance claim
%%%
tag := "part-11"
%%%

## Exercise 5.3 · From timestamps to a report

For each batch, subtract the first start from the final end in integer nanoseconds. Divide by 20 million to express the mean launch time in milliseconds. The middle sorted durations are 91,086,562 and 40,989,947 ns for whole batches. The ratio is unchanged by dividing both by the same constant.

The [replay script](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/review.py) checks file digests, event order, group sizes and the recorded report. Run these commands in the volume directory, even on a machine without a GPU.

```
python code/opencl/review.py code/opencl/evidence
python code/timing.py code/opencl/evidence/benchmark.log
```

## What to preserve on another GPU

The [device log](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/evidence/environment.log) identifies Intel UHD Graphics, 32 compute units, 64 KiB of local memory, unified memory and driver 32.0.101.7076. Clang 23.1.8 built the host. The OpenCL 3.0 NEO driver built OpenCL C 1.2 kernels. Clocks were left at desktop defaults. Preserve the build command, flags and exact driver alongside the input formula and timed region.

For NVIDIA, inspect the actual device and compiler before replacing the sample target below. Choose an unused run directory. A successful run checks all shapes, invokes three diagnostics, times and regenerates its summary twice.

```
nvidia-smi
nvcc --version
compute-sanitizer --version
python code/validate_gpu.py fresh-run --arch sm_80
```

Read all three reports before accepting a timing. Keep new observations separate from the [archived Intel session](https://github.com/AItoBit/programming-ai-cryptography-books/tree/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/evidence).

# 32M   A grid with two exact answers
%%%
tag := "part-12"
%%%

Consider diffusion on the unit square with zero boundary values and diffusivity one. Begin with sin(πx) sin(πy). Differentiating twice in each direction gives a Laplacian of minus twice π squared times the field. At time 1/128 the continuous amplitude is exp(−π²/64).

The [Fortran solver](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/src/serial.f90) divides each edge into N intervals. Take h = 1/N and a time step of h²/8. Exactly N²/16 steps reach the target for these grids. An explicit update takes half the center plus one eighth of each axial neighbor. The weights sum to one and stay nonnegative. Applied to a difference field, this bounds the new maximum absolute discrepancy by the previous maximum.

## Separate discretization from implementation

The two neighbors in each direction sum to twice cos(π/N) times the center for this mode. A single step multiplies it by the square of cos(π/(2N)). Raising that factor to the step count gives the exact discrete reference. The [Julia verifier](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/verify.jl) found a maximum discrepancy below 2.36e-13 from this trajectory.

```
N | Steps | Max error | Grid L2 | Order
32 | 64 | 5.311294e-5 | 2.655647e-5 | —
64 | 256 | 1.327214e-5 | 6.636072e-6 | 2.000662
128 | 1,024 | 3.317655e-6 | 1.658828e-6 | 2.000165
256 | 4,096 | 8.293901e-7 | 4.146950e-7 | 2.000041
```

These [errors](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/results/errors.csv) use the continuous solution. Grid L2 is h times the Euclidean norm. Order is the base-two logarithm of consecutive maximum-error ratios. Joint refinement gives second order because the time step shrinks quadratically.

# 32M   What a row exchange costs
%%%
tag := "part-13"
%%%

The [parallel solver](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/src/parallel.f90) distributes the N minus one interior rows as evenly as possible. The first ranks receive any extra rows. A [C adapter](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/src/mpi_adapter.c) posts receives and sends to adjacent ranks, then completes all requests. Each rank updates its own rows into a second buffer. The final gather is outside timing.

At N = 128 every interface sends two rows of 127 doubles per step. Across 1,024 steps two ranks send 2,048 messages and 2,080,768 bytes. Four ranks send 6,144 messages and 6,242,304 bytes. All eight parallel fields matched their serial counterparts byte for byte, including one-row and uneven partitions.

## Nine timed integrations after one warm-up

```
Solver | Work ms | Exchange ms | Total ms | Middle half, ms
Serial | 21.2133 | 0 | 21.2133 | 19.59 to 24.09
MPI 1 | 21.2351 | 0 | 21.2351 | 18.84 to 22.60
MPI 2 | 8.9770 | 7.4785 | 16.4555 | 14.73 to 17.96
MPI 4 | 23.6608 | 5.1185 | 28.7793 | 12.22 to 35.46
```

Each total uses the slowest rank in the median trial. The two components come from that same rank and trial. Exchange includes waiting. Startup, gathering and file writes are excluded. See the [72 rank records](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/results/rank_times.csv).

GNU Fortran 16.2.0 and Intel MPI 2021.20.0 used shared memory with core pinning. Two ranks had the best median. The four-rank spread on a shared desktop warrants independent process launches before drawing a scaling conclusion.

# 32D   A residual can tell half the story
%%%
tag := "part-14"
%%%

Let e contain 16 ones and v alternate between plus one and minus one. They are orthogonal with equal length. Choose τ as two raised to minus p. Construct a system whose exact solution and most sensitive direction are known.

```
A = I - (1 - tau) e e^T / 16
b = tau e + v
x = e + v
```

The projector onto e leaves e unchanged and annihilates v. Thus A scales e by τ and preserves every orthogonal direction. The spectral condition number is exactly two raised to p. For the candidate v, the missing solution component is all of e, but the residual contains only τ times e.

## A probe independent of the solver

Divide the Euclidean residual norm by the norm of b and the solution error norm by the norm of x. For this candidate the squared ratios are respectively τ²/(1 + τ²) and one half. At p = 46 the [probe](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/results/probe.csv) gives a relative residual of 1.4211e-14 and relative error of 0.707107.

In general, apply the inverse matrix to the residual and use the norm inequality on both that product and Ax. The relative forward error is at most the condition number times the relative residual. At p = 22 a residual of 1e-12 therefore guarantees only about 4.19e-6 in forward error. A target of 1e-9 needs a stronger test.

The [Lean model](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Mixed.lean) clears denominators in the two orthogonal coordinates. It checks how the residual can shrink arbitrarily while the lost fraction of solution energy stays fixed.

# 32D   How many corrections are enough?
%%%
tag := "part-15"
%%%

The [Julia implementation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/refine.jl) factors the rounded matrix once in binary32 with partial pivoting. Both arms start from the same low-precision solve. Each recomputes the residual and solves for a correction with the cached factors. One arm stays in binary32. The mixed arm computes residuals and updates in binary64. Their individual effects remain confounded.

Julia 1.11.9 with MPFR 4.2.1 at 256 bits checks both arms against the original system. Require relative residual at most 1e-12 and relative solution error at most 1e-9, within eight corrections.

```
p | Low final error | Mixed steps | Mixed residual | Mixed error
4 | 8.13e-7 | 1 | 1.24e-14 | 8.92e-15
12 | 3.55e-4 | 2 | 1.06e-14 | 2.28e-11
16 | 2.10e-3 | 4 | 1.04e-14 | 4.15e-10
20 | 1.15e-1 | 6 | 2.12e-15 | 4.37e-10
22 | 5.05e-2 | 8 | 6.23e-16 | 2.31e-10
24 | 1.18 | 8 | 1.99e-10 | 1.43e-3
```

At p = 22 the [fifth mixed correction](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/results/trace.csv) reached 8.87e-13 in residual but missed the error budget by a factor of 748. The eighth passed. At p = 24 both tests still failed. At p = 25, 30 and 46 the rounded rows sum to zero. The solver refuses the singular matrix.

An [independent audit](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/verify.py) checked twelve systems. C++ reproduced all 688 residual entries. The [CUDA residual stage](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/residual.cu) cross-compiled and awaits NVIDIA execution.

# 32P   The same field on every device
%%%
tag := "part-16"
%%%

A fair accelerator comparison begins before compilation. The [input manifest](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/data/manifest.json) fixes the shape, byte length and SHA-256 of each little-endian binary32 file. The same bytes feed the CPU and GPU. Never regenerate nominally similar random data on each machine.

## Reproduce the addition order

At each point take zero outside the field. Add north to south and west to east separately. Add these two rounded sums. Multiply by one eighth and add half the center. Flatten the result in row-major order and zero-pad the last group of 256. In each group reduce at strides 128, 64, 32, 16, 8, 4, 2 and 1. Repeat on the partial sums.

The balanced field has 513 rows and 517 columns. Its 265,221 entries shrink to 1,037 partials, then five, then one. The [binary32 reference](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/scripts/reference.py) specifies each intermediate rounding. The positive and mixed inputs have shapes 64 by 64 and 257 by 263. A second reference represents inputs in units of two to the minus 23 and stencil outputs in units of two to the minus 26. Its integer totals reveal losses the first reference can reproduce.

## A source whose strength is known

Place 2,048 input units at the center between opposite mirrored halves. Each background pair cancels by symmetry. The interior impulse contributes four times its strength at the center and once to each neighbor in output ticks. The exact total is 16,384 ticks. The fixed reduction returns 12,288. All three implementations lose one quarter of the signal. Re-adding the same rounded field in [wide integer ticks](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/results/orders.csv) recovers it for this fixture.

# 32P   Agreement and scientific accuracy
%%%
tag := "part-17"
%%%

The cell limit was 2e-7. The largest observed cell error was 2.9802e-8. Every sum error divided by absolute contribution mass passed a 2e-6 limit. A separate limit of 1% of the true signal failed on the balanced input. These tests answer different scientific questions.

```
Backend | Field | Median ms | Total ms | Absolute sum error
Intel GPU | Positive | 0.1778 | 27.0046 | 4.3020e-5
Intel GPU | Mixed | 0.2820 | 40.9380 | 1.1817e-5
Intel GPU | Balanced | 1.3376 | 138.1027 | 6.1035e-5
C++ CPU | Positive | 0.0120 | 1.1597 | 4.3020e-5
C++ CPU | Mixed | 0.2196 | 23.8187 | 1.1817e-5
C++ CPU | Balanced | 1.0939 | 126.9709 | 6.1035e-5
Fortran CPU | Positive | 0.0060 | 0.6346 | 4.3020e-5
Fortran CPU | Mixed | 0.1199 | 12.6729 | 1.1817e-5
Fortran CPU | Balanced | 1.3633 | 166.9409 | 6.1035e-5
```

Each [row](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/results/summary.csv) covers five processes with three warm-ups and 21 timed operations apiece. Totals sum all 105 intervals, including copies, both kernels, output return and synchronization. Allocation and checks are outside. All 45 final buffers matched the binary32 reference.

The Intel GPU ran OpenCL C 1.2. Clang 23.1.8 and GNU Fortran 16.2.0 built serial controls on the i3-N305. The [CUDA and HIP builds](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/BUILD-GPU.md) produced device code and host objects. The second physical accelerator comparison remains pending. Carry the same files, flags, checks and timing boundary to the next machine.

# 32F   Exchange a deeper boundary
%%%
tag := "part-18"
%%%

Solve a 64 by 64 system with zero exterior values. Starting at zero, update each cell simultaneously in binary64. Use the preceding field only. The sum of four neighbors changes by at most four times the largest change in a cell. Division by five gives a contraction factor of at most 0.8.

```
b(i,j) = 1 + ((17*i + 13*j) mod 31) / 32
A(x)   = 5*x - north - south - west - east
next   = (b + north + south + west + east) / 5
```

A grid point after s steps depends only on its starting neighborhood within s grid edges. Inductively, each step adds at most one edge to the dependency radius. This observation trades redundant work for fewer communications.

The [MPI solver](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study/src/solver.cpp) exchanges s rows and takes s steps. Each step consumes one layer of valid halo. Recomputing borrowed rows keeps every owned point current. All depths refresh and check the true relative maximum-norm residual every eight steps against 1e-8.

## Two Linux guests on one physical host

```
Depth | Sends | Bytes | Steps | Updates | Median ms
1 | 220 | 104,720 | 88 | 360,448 | 211.900
2 | 132 | 104,720 | 88 | 366,080 | 129.956
4 | 88 | 104,720 | 88 | 377,344 | 140.240
8 | 66 | 104,720 | 88 | 399,872 | 95.365
```

Each guest ran one MPICH rank over virtual TCP. All [32 solves](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study/results/guest.csv) reached a residual of 2.24727e-9. Depth eight won all eight pairs despite 10.94% extra updates. The median paired speedup was 2.71 with a middle half of 2.03 to 5.53. Dividing the table medians instead gives 2.22. These timings include emulation and virtual networking. They establish a local result. No physical two-host cluster was available.

# 32F   When does extra work pay?
%%%
tag := "part-19"
%%%

For P ranks there are D = 2(P − 1) directed interfaces. Let K be the iteration count, C the number of residual checks and R the padded row size in bytes. For depths dividing K, solution exchanges contribute D times K/s sends. Each check adds one exchange and a tree reduction with broadcast.

```
sends   = D * (K/s + 2*C)
payload = D * ((K+C)*R + 8*C)
```

Here K = 88, C = 11 and R = 528. A deeper exchange combines the same rows into fewer sends. The count includes application payload and excludes network headers.

## The break-even calculation

An interior rank saves two starts per step times the fraction 1 − 1/s. It repeats W(s − 1) cell updates per step on average, for W columns. With fixed bandwidth, startup α and cost γ per update, depth s above one pays when α exceeds sWγ. This assumes no overlap, unchanged per-cell cost and sufficient local rows.

On four native ranks the [repeat trials](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study/results/summary.csv) favored depth eight on TCP loopback in 20 of 20 pairs, from 12.036 to 4.420 ms. With shared memory it won four of 20, from 0.477 to 0.539 ms.

The [model scenarios](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study/results/projections.csv) are projections. At 1,024 ranks on an 8,192 by 256 grid with 5 microsecond starts, 5 GB/s and 1 ns per update, depths one, four and eight project to 3.003, 2.740 and 2.775 ms. Depth four wins this scenario. The optimum changes with the assumptions.

# What Lean can establish
%%%
tag := "part-20"
%%%

Let f give the signed product at an inner index of one cell. Define its first sum recursively, starting at zero and adding the next product. Induct on the length of a second interval to split a sum at any earlier endpoint. A second induction on the number of tiles joins adjacent width-w intervals.

## From intervals to clipped tiles

Padding sets every term beyond the true length k to zero. Division with remainder gives enough blocks to cover k for every positive width. Joining those two facts yields the following [checked statement](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Matrix.lean).

```
theorem all_widths (f : Nat → Int) (k w : Nat) (hw : 0 < w) :
    tiled (pad f k) w (blocks k w) = firstSum f k :=
  tiled_dot f k w _ (covers k w hw)
```

The [evidence module](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Evidence.lean) also checks the two medians in integer nanoseconds, paired wins and an ordered release rule. Its input durations are literals. Reconstruct them from the event file before relying on that theorem.

## Four related arguments

[Heat](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Heat.lean) clears the denominator eight to prove a maximum principle. [Mixed](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Mixed.lean) evaluates squared norms of the error probe. [Accelerators](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Accelerators.lean) checks opposite contributions and the signal budget. [Communication](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Communication.lean) proves the payload regrouping identity and evaluates the guest counts.

The [executable](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Main.lean) exercises finite shapes in addition to the proofs. These models use mathematical integers. Linking their premises to compiled programs still requires bounds, implementation review and hardware tests.

# Reproduce the results in order
%%%
tag := "part-21"
%%%

Start in the volume directory of [the code revision](https://github.com/AItoBit/programming-ai-cryptography-books/tree/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles). Keep line endings unchanged for byte comparisons. The recorded Python version was 3.12.14. Install NumPy 2.3.5 for the accelerator replay. Keep assertions enabled.

## 32U and the proof library

```
python -B -m unittest discover -s code -v
g++ -std=c++17 -O2 -Wall -Wextra -Werror -pedantic code/flat.cpp -o flat
g++ -std=c++17 -O2 -Wall -Wextra -Werror -pedantic code/tile_host.cpp -o host
./flat
./host
python code/opencl/review.py code/opencl/evidence
(cd lean && lake build && lake env lean --run Main.lean)
```

Expect nine Python tests, 500 C++ comparisons, 729 simulated shapes and a successful event replay. Use the [GPU procedure](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/opencl/README.md) for a fresh Intel run and Section 11 for CUDA. A source export may lack a Git revision, so retain its input digests.

## The four companion studies

```
julia --startup-file=no 32M-heat/verify.jl 32M-heat/results
python 32D-mixed/verify.py 32D-mixed/results
python -B evidence/replay/replay.py
```

The [Fortran instructions](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/README.md) include MPI build commands. The [Julia experiment](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32D-mixed/README.md) can generate a fresh trajectory. The [last command](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/evidence/replay/README.md) replays archived observations and compares four regenerated tables byte for byte. It covers 945 operation times and 1,504 solves. Repeating an analysis on saved samples cannot quantify variability across new launches. Retain independent runs separately.

# Sources and experimental records
%%%
tag := "part-22"
%%%

## Matrix multiplication and profiling

The [five-chapter draft](https://github.com/AItoBit/programming-ai-cryptography-books/tree/462b16d08fe08af6725a6a7b62a31e15b2e5330c/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles) supplies the starting kernels and exercises. The [validated sources](https://github.com/AItoBit/programming-ai-cryptography-books/tree/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles) include the new diagnostic runner, OpenCL implementation and Lean library. See the [host and build records](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/evidence/README.md) for compiler versions, flags and the stopped NVIDIA attempt.

NVIDIA's [CUDA C++ Best Practices Guide](https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/index.html) explains shared-memory reuse in matrix multiplication. The [Compute Sanitizer manual](https://docs.nvidia.com/compute-sanitizer/ComputeSanitizer/) defines the diagnostic tools. The Khronos [OpenCL API specification](https://registry.khronos.org/OpenCL/specs/unified/html/OpenCL_API.html) defines event profiling and queue timestamps.

## Numerical methods

The [MIT lecture on stability](https://ocw.mit.edu/courses/18-336-numerical-methods-for-partial-differential-equations-spring-2009/c7c12accea163007923288875bb42604_MIT18_336S09_lec14.pdf) develops Fourier-mode analysis for diffusion. The [MPI 4.1 standard](https://www.mpi-forum.org/docs/mpi-4.1/mpi41-report.pdf) specifies point-to-point operations, completion and timing.

Erin Carson and Nicholas J. Higham, [Accelerating the Solution of Linear Systems by Iterative Refinement in Three Precisions](https://doi.org/10.1137/17M1140819), SIAM Journal on Scientific Computing 40, A817–A847 (2018), distinguish the precisions used for solving, updating and forming residuals. The [MPFR manual](https://www.mpfr.org/mpfr-current/mpfr.html) documents the high-precision arithmetic used by the Julia reference.

## Data provenance

The full [accelerator study](https://github.com/AItoBit/programming-ai-cryptography-books/tree/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators) and [communication study](https://github.com/AItoBit/programming-ai-cryptography-books/tree/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study) contain their own manuals, scripts and raw outputs. Their [replay record](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/evidence/replay/checks.txt) distinguishes regenerated results from model projections. The numerical observations in this book come from these experiments and the accompanying matrix, heat and refinement runs. The cited manuals describe methods and interfaces.
