import VersoManual

open Verso.Genre Manual

#doc (Manual) "Reproducing Scientific Results Across Accelerators" =>
%%%
authors := ["AItoBit"]
%%%

An experiment in CUDA C++, HIP C++ and Fortran, with measurements on an Intel GPU through OpenCL and two CPU controls. The postdoctoral problem is to separate repeatable arithmetic from a trustworthy scientific answer.

# The answer everyone got wrong
%%%
tag := "finding"
%%%

A small signal survives after positive and negative readings cancel. Three implementations return exactly the same bits. Each one misses a quarter of the signal. Would you sign off on the result?

## The observation

The input is a 513 by 517 field with an antisymmetric background and a known central perturbation. A five-point smoothing step spreads the perturbation across neighboring cells. A reduction then sums the smoothed field. The exact result is `0.000244140625`. The fixed binary32 tree returns `0.00018310546875`. That result is exactly three quarters of the target.

A second calculation uses the same rounded field and adds its entries in integer units small enough to represent every value. It recovers the entire signal. On this particular grid the discrepancy originates in the final reduction. No change to the stencil is needed to explain it.

## What was reproduced

One Intel UHD GPU and two serial CPU controls processed identical input files on one computer. The last output of each of 45 process launches matched an independent binary32 implementation, byte for byte. The timing archive contains 945 complete operations, including copies. Every interval was recorded, and only the final output of each launch was checked.

The [study directory](https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators) includes the CUDA and HIP kernels for the next machine. A second physical GPU was unavailable. The two-accelerator comparison remains pending. CPU controls answer a question about arithmetic and provide timing context. They cannot close that comparison.

## The decision

Require separate evidence for input identity, conformance to the prescribed execution order and accuracy against a mathematical reference. For a small residual signal, also require an error limit stated in units of the signal itself. The experiment below passes the first checks and exposes a failure on the last one.

# Freeze the inputs before moving
%%%
tag := "inputs"
%%%

If two machines generate their data separately, a difference in conversion or random number generation can masquerade as a device effect. This experiment distributes three binary files. Each contains H times W little-endian binary32 values in row-major order, with no header or row padding. The last index varies fastest.

```
Case     | Shape     | Cells   | File bytes | SHA-256 prefix
Positive | 64 x 64   | 4,096   | 16,384     | 4cb94abaa5f3
Mixed    | 257 x 263 | 67,591  | 270,364    | eb33c22a6901
Balanced | 513 x 517 | 265,221 | 1,060,884  | 793c05e922d5
```

The [manifest](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/data/manifest.json) records every digit of each digest. Before timing, the harness checks the dimensions, hashes and agreement with the generator. After every launch it compares the original bytes with the file again. The digest of the actual input accompanies each output check.

## A generator with a precise range

Start each case from the same 32-bit state. Update before taking each sample. The following recurrence specifies the data, including the choice of high bits. It is a reproducibility fixture. The three cases deliberately share some structure.

```
state = 0x32A17E11
state = (1664525 * state + 1013904223) mod 2^32
m     = floor(state / 256) - 2^23
x     = m / 2^23
```

The positive case takes absolute values. The mixed case keeps the signs. For the balanced case, generate the first half, insert the integer 2,048 at the center, then append the negated first half in reverse order. Scale every entry by the same power of two. No input requires rounding when stored in binary32.

## Why use three shapes?

The small grid emphasizes fixed overhead. The odd rectangle exercises edge indexing and several incomplete groups. The last grid tests whether cancellation can defeat an otherwise reproducible pipeline. Change one fixture only by giving it a new name and a new reference result.

# A neighborhood with no wraparound
%%%
tag := "stencil"
%%%

Each point reads itself and its four compass neighbors from the unchanged input. A missing neighbor contributes zero. The output is stored separately, so no thread can read another thread’s newly smoothed value. The operation covers boundary points as well as the interior.

```
a = round32(north + south)
b = round32(west + east)
c = round32(a + b)
y = round32(0.5 * center + 0.125 * c)
```

Within this experiment both multipliers are exact binary scalings. The parentheses on the four neighbors still matter. Pairing north with west would produce a different rounding path.

## Check a boundary by hand

For a corner containing 8 with adjacent values 4 and 2, the stencil gives 4.75. Renormalizing the remaining weights would change the answer. At the right margin, the next address is the start of another row, so an east neighbor exists only when the column plus one is less than W.

## A conservation check with a boundary term

Write d for the number of in-grid neighbors of an input cell. In the sum of outputs, that input contributes half of itself at its own site plus one eighth at each neighbor. Its total coefficient is therefore `(4 + d)/8`. An interior impulse retains all its mass, an edge impulse retains seven eighths and a corner impulse retains three quarters on these grids.

The coefficient is the same at opposite points under a half-turn. In the balanced fixture their values have opposite signs. All such terms cancel in exact arithmetic. The central perturbation has four neighbors, so it survives with weight one.

# Make the addition tree explicit
%%%
tag := "tree"
%%%

A parallel reduction needs a rule for which partial sums meet. Divide the flattened field into consecutive groups of 256. Load one entry per lane into local memory. A lane past the end loads positive zero. Every lane participates in each barrier, even when it contributes no data.

```
for stride in 128, 64, 32, 16, 8, 4, 2, 1
    synchronize the group
    if lane < stride
        tile[lane] = round32(tile[lane] + tile[lane + stride])
write tile[0] once per group
repeat on the ordered partial sums until one value remains
```

## Follow eight lanes

Shrink a group to eight entries for illustration. The first pairs are (0,4), (1,5), (2,6) and (3,7). The next pairs are (0,2) and (1,3) among the partials. Combining positions 0 and 1 then covers all eight inputs once. An adjacent-pair tree also covers them once, with different parentheses.

```
Case     | Initial count | After pass 1 | After pass 2 | After pass 3
Positive | 4,096         | 16           | 1            | finished
Mixed    | 67,591        | 265          | 2            | 1
Balanced | 265,221       | 1,037        | 5            | 1
```

## Why the schedule travels

A stage reads the upper half of the active range and adds it to the lower half. Each destination has a single writer. A barrier separates the producer and consumer stages. Distinct blocks write disjoint partials and a later kernel reads them in block-index order. Execution order across blocks cannot change these pairings.

This choice spends barriers and scratch space to pin the operation graph. No final atomic update races to decide the last few additions. The block width is a numerical parameter as well as a tuning choice.

# Build an exact reference
%%%
tag := "oracle"
%%%

A second floating-point program might copy the same mistake. The first oracle instead works with signed integers. Each frozen input is m divided by 2 to the power 23. Express every exact output in units of 2 to the power minus 26, called ticks here. One tick is approximately `1.490116119e-8`.

```
q[i,j] = 4*m[i,j] + m[N] + m[S] + m[W] + m[E]
exact output at i,j = q[i,j] / 2^26
exact sum           = sum(q) / 2^26
```

## Why the integers fit

Every input integer has magnitude at most 2 to the power 23. The absolute coefficients in a row add to at most eight. Hence every q has magnitude at most 2 to the power 26. Even 16 million such cells sum in magnitude to less than 2 to the power 50. A signed 64-bit accumulator has ample headroom. Scaling back into binary64 is exact because the integer needs fewer than 53 significant bits.

## Verify by counting contributions twice

The vectorized oracle in [reference.py](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/scripts/reference.py) forms one numerator for each output, using zero padding. An independent scalar program in [scalar replay](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/scripts/order_test.py) instead multiplies each input integer by four plus its in-grid degree. This second formula never indexes a neighboring row to obtain the mathematical sum. It catches a different class of indexing mistakes.

The scalar program also emulates the prescribed binary32 computation. It rounds after each addition by packing a float and reading it back. The intermediate sums of two binary32 values on this bounded lattice fit exactly in binary64 before that rounding.

## Keep the field as evidence

The binary output consists of the row-major field followed by one binary32 sum. Hashing both catches permutations that a scalar check might miss. The recorded digest can be verified by regenerating the entire expected buffer. An output that differs from the prescribed bits is retained by the launcher for diagnosis.

# Three numerical tests
%%%
tag := "tests"
%%%

Set the tests before inspecting timings. Let S be the exact sum, T the computed scalar and A the sum of the exact stencil applied to the absolute values of the inputs. A measures the magnitude of the original contributions before they cancel. All three archived values of A are positive.

```
Question             | Test                         | Limit
Local accuracy       | max absolute cell error      | 2e-7
Arithmetic accuracy  | abs(T - S) / A               | 2e-6
Signal recovery      | abs(T - S) / abs(S)          | 1%
```

In addition, the reproducibility test compares every bit against the prescribed tree. The first two limits concern floating-point error. The third is a chosen experimental requirement for these nonzero targets. For a zero target the script requires exact zero for the signal test. A physical application should select an absolute noise floor in its own units.

## Deriving the arithmetic budget

Under round-to-nearest, a normal binary32 addition introduces a relative perturbation of magnitude at most `u = 2^-24`. Scaling by the powers of two here is exact. A contribution crosses at most three rounded additions in the stencil and eight more per reduction pass. Three passes give a longest path of 27 additions.

Expand the final result as a sum of original weighted inputs, each multiplied by its path’s factors of one plus a perturbation. For d additions, the largest departure of such a product from one is bounded by `gamma(d) = d*u/(1 - d*u)` when d times u is below one. This follows by bounding the product by the binomial expansion and summing a geometric majorant.

By the triangle inequality the cell error is at most gamma(3) times the local absolute contribution, itself at most one. The total error is at most gamma(27) times A. The two factors are approximately `1.79e-7` and `1.61e-6`. This justifies the first two thresholds for the specified arithmetic and shapes. Neither bound promises a small error relative to S.

# What one measurement includes
%%%
tag := "protocol"
%%%

A host program starts a fresh process for each grid and backend launch. It reads the immutable input, selects a device, allocates buffers and prepares the kernels. Three complete untimed warm-ups precede 21 timed operations. There are five launches per grid and implementation. The case order rotates by one position between launch rounds.

```
Start wall timer
    Copy the input to the working buffer
    Produce the full neighborhood field
    Reduce that field to a scalar using all passes
    Return the entire field and scalar to the caller
    Wait for completion on the accelerator
Stop wall timer
```

The total includes command submission, transfers, stencil work, reduction, waits and retrieval. A clock stopped at the final kernel launch could miss most of an asynchronous computation. Timing here excludes process startup, runtime compilation, allocation, warm-up, disk I/O, validation and teardown. The result measures a warmed operation with host-visible outputs.

## Two different sample sizes

The 105 timings per row come from five launches times 21 iterations. Only the final output of each launch is exported and checked. With three implementations and three cases this gives 945 timing samples and 45 full output checks. A transient error confined to an earlier iteration could escape this design. To check every operation, set the trial count to one and increase the launch count.

## Comparing runtimes responsibly

We report the pooled median and inclusive 25th and 75th percentiles. We also keep the range of the five launch medians. Within-launch measurements share buffers, driver state and recent device load. Treating them as independent replications would give a misleading impression of precision.

The GPU, C++ and Fortran series ran in that order on a shared desktop. Their timings quantify this session. They cannot separate compiler effects from memory layout, scheduling and the costs of different interfaces.

# Hardware and compiler record
%%%
tag := "machine"
%%%

The host ran Windows 11 Home build 26300 with an Intel Core i3-N305, eight CPU cores and 8 GiB of memory. Only one physical GPU was exposed. The device and both CPU controls used the same host and files. No clock frequency or power policy was forced. Affinity and background activity were uncontrolled.

## Measured GPU

Intel UHD Graphics, device 0, reported 32 compute units, unified host memory and a maximum clock of 1,250 MHz. The driver was 32.0.101.7076 with the OpenCL 3.0 NEO runtime. Instantaneous clocks, temperatures and external memory traffic were not sampled.

Clang 23.1.8 built the C++17 host with `-O3 -fno-fast-math -ffp-contract=off` and `-DNDEBUG`. The device compiler supplied by the driver built OpenCL C 1.2 with `-cl-std=CL1.2` and contraction disabled in the kernel source. Its separate internal compiler revision was unavailable. The in-order queue issued a blocking write, kernels, two blocking reads and a completion call.

## Measured CPU controls

Clang 23.1.8 built the serial C++17 control at the same optimization level and floating-point settings. GNU Fortran 16.2.0 used the 2008 language standard at `-O3` with fast math and contraction disabled. GNU C++ 16.2.0 built its front end. Fortran places the column index first in a padded array. The C++ control checks bounds while indexing each flat row.

Both controls include copies. C++ uses a steady clock. Fortran uses a 64-bit system clock. Python 3.12.14 and NumPy 2.3.5 generated and audited the fixtures outside the timing window.

## Still open

CUDA and HIP device execution remains pending. The [runtime records](https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/results) preserve the observed hardware, toolchain strings, options, source and executable hashes, tolerances and start times. No CPU row is a substitute for a second accelerator.

# The measured cost of a complete run
%%%
tag := "timing"
%%%

All times are milliseconds. Each row covers 105 complete operations. The median describes a typical operation and the last column adds the 105 timed intervals. Quartiles use inclusive interpolation. The two CPU implementations are controls on the same processor.

```
Device / code | Case     | Median | P25    | P75    | Total
Intel GPU     | Positive | 0.1778 | 0.0994 | 0.3179 | 27.0046
Intel GPU     | Mixed    | 0.2820 | 0.2257 | 0.4816 | 40.9380
Intel GPU     | Balanced | 1.3376 | 0.9474 | 1.6534 | 138.1027
C++ CPU       | Positive | 0.0120 | 0.0098 | 0.0123 | 1.1597
C++ CPU       | Mixed    | 0.2196 | 0.1505 | 0.2397 | 23.8187
C++ CPU       | Balanced | 1.0939 | 0.8167 | 1.4587 | 126.9709
Fortran CPU   | Positive | 0.0060 | 0.0057 | 0.0063 | 0.6346
Fortran CPU   | Mixed    | 0.1199 | 0.1109 | 0.1303 | 12.6729
Fortran CPU   | Balanced | 1.3633 | 1.1054 | 1.6389 | 166.9409
```

## What the spread means

On the largest grid, the GPU median was 1.3376 ms. The five individual launch medians ranged from 0.6966 to 1.7082 ms. The serial C++ median was 1.0939 ms and the Fortran median was 1.3633 ms. This spread is large enough to make a narrow ranking sensitive to the particular run.

The smallest case returns only 4,096 values and a scalar. The fixed cost of an OpenCL call sequence is a plausible explanation for the gap with serial code. The data do not isolate kernel execution from transfers or submission. A follow-up would retain the same total timer and add event timestamps for each phase.

On unified memory a host-to-device API call does not establish that a physical bus carried a particular number of bytes. A resident-data workload that returns only the scalar also answers a different performance question.

# Same bits, different error scales
%%%
tag := "error"
%%%

Every checked output matched the prescribed binary32 implementation. Consequently the errors in this table apply separately to the Intel GPU, serial C++ and serial Fortran. Each backend has five final-output checks per case. The [per-backend summary](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/results/summary.csv) retains full precision and all nine rows.

```
Case     | Max cell error | Cell RMS | Sum error | Error / A | Signal test
Positive | 2.9802e-8      | 1.477e-8 | 4.3020e-5 | 2.117e-8  | pass
Mixed    | 2.9802e-8      | 9.260e-9 | 1.1817e-5 | 3.500e-10 | pass
Balanced | 2.9802e-8      | 9.247e-9 | 6.1035e-5 | 4.606e-10 | fail
```

## Locate the discrepancy

Let U be the exact sum of the rounded field values. Split the signed scalar error into two terms. The first measures the effect of rounding the stencil. The second measures the additions in the reduction. Their signs matter.

```
T - S = (U - S) + (T - U)
```

```
Case     | Stencil contribution | Reduction contribution | Combined
Positive | +2.9802e-8           | -4.3049e-5             | -4.3020e-5
Mixed    | -2.0266e-5           | +3.2082e-5             | +1.1817e-5
Balanced | 0                    | -6.1035e-5             | -6.1035e-5
```

In the mixed case, errors of opposite signs partly compensate. In the balanced case, the rounded field retains the exact total, even though individual cell errors remain. Every bit of the observed scalar discrepancy in that case arises from the reduction.

## Why a small normalized error can matter

For the balanced field A is about 132,498 while the target is just `2^-12`. The ratio A divided by the magnitude of S exceeds 542 million. Multiplying a tiny error relative to A by this factor gives a 25% error relative to S. A residual near zero deserves its own accuracy requirement.

# Change only the summation rule
%%%
tag := "order"
%%%

Hold the rounded neighborhood output fixed. Compare three reductions of exactly those values. The first follows the measured 256-lane tree. The second adds from the first to the last element in binary32. The third converts each value to integer ticks, accumulates in a wide integer and scales back once.

```
Case     | Tree error | Left fold error | Wide error
Positive | 4.3020e-5  | 4.4526e-4       | 2.9802e-8
Mixed    | 1.1817e-5  | 1.7966e-4       | 2.0266e-5
Balanced | 6.1035e-5  | 3.0547e-5       | 0
```

These are absolute errors against the exact mathematical sum. The last two columns come from a separate host analysis. No additional device timing is assigned to either column. The [independent program](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/scripts/order_test.py) reconstructs the rounded field and verifies its bytes and appended tree result against the recorded hashes.

## Recover the missing quarter

The exact balanced signal contains 16,384 ticks. The measured tree returns 12,288 ticks. Left-to-right accumulation gives 14,334 ticks. The wide sum recovers all 16,384. Its exactness here relies on a known common unit and a bounded integer sum.

## A warning about the mixed case

The wide accumulator removes the reduction error on the rounded field. On the mixed grid that makes the final error against S larger, because the original reduction happened to cancel part of the stencil error. It would be a mistake to prefer an inaccurate reduction on this evidence. Keep both components of the error budget visible.

# Port the dependency graph
%%%
tag := "port"
%%%

The [CUDA entry point](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/src/cuda.cu) and [HIP entry point](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/src/hip.cpp) select their runtime APIs around the same kernel definitions. Each assigns one output point to one thread. The branch that rejects a padded thread appears only in the stencil, where no barrier follows. In the reduction, padded threads participate with zero.

## Resource use

For N cells, both operations require linear work. The stencil uses two arrays of N floats. The reduction allocates two further arrays of ceiling(N/256) floats each. One group uses 1,024 bytes of shared storage for 256 binary32 values. A full group performs 255 additions, with eight stages. A partial group pays the same cost due to zero padding.

Separate passes provide a global ordering boundary. For N up to 16 million the device needs at most three passes. The stencil reads nearby points repeatedly. Cache reuse, local tiling and scheduling can change memory traffic. An operation count alone cannot tell us the number of bytes fetched from device DRAM.

## Build evidence and its limits

Clang 23.1.8 with CUDA 12.9 headers produced PTX for `sm_80` and a separate host object. Clang 20.1.8 with HIP 6.4.3 headers and device libraries produced AMDGCN assembly for gfx90a and a host object. These were cross-compilation checks. Neither target was linked and timed on a matching physical GPU here.

## How a future run can disagree

A compiler may reassociate a sum under relaxed rules. Changing the group width changes which inputs meet, even if every addition is individually correct. A missing barrier can create a scheduling-dependent race. First compare the stored fields, then reconstruct each partial array in block order. The first divergent stage helps distinguish a stencil indexing error from a reduction issue.

The same arithmetic is implemented separately in [OpenCL](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/src/opencl.cpp), [C++](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/src/cpu.cpp) and [Fortran](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/src/fortran.f90). That independence makes agreement informative.

# Replay the local evidence
%%%
tag := "replay"
%%%

Use a short checkout path. From the study directory, prepare Python 3.12 with NumPy 2.3.5. Examining the archived evidence requires no GPU. Use a new filename for any regenerated summary.

```
python -m pip install numpy==2.3.5
python scripts/reference.py
python scripts/order_test.py
python scripts/audit.py results/opencl results/cpu \
  results/fortran --out replay.csv
```

The first program verifies the generator and the files. The second checks the exact sums by contribution counts and every recorded output digest by scalar emulation. The audit recomputes the timing summaries and checks source hashes, tolerances, sample counts, trial order and errors.

## Rebuild a serial control

```
c++ -O3 -std=c++17 -fno-fast-math -ffp-contract=off \
  src/main.cpp src/cpu.cpp -o bench-cpu
python scripts/test_backend.py ./bench-cpu
python scripts/measure.py --exe ./bench-cpu --backend cpu \
  --flags "C++17 O3 strict FP, contraction off" \
  --host "record CPU, RAM and system conditions" --out new-cpu
```

For an actual report, supply the exact compiler, flags and machine description. The executable records compiler and runtime strings too. The [build guide](https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators) includes GNU Fortran and Intel OpenCL commands. A new output directory protects earlier measurements. Keep the input manifest with the generated records.

## Failure tests

The three measured backends each passed grids of 1 by 1, 1 by 255, 256 by 1, 3 by 87, 17 by 15 and 257 by 263. Each also rejected a truncated input. These checks exercise corners, thin domains, a full block, incomplete groups and recursive reduction. The unavailable OpenCL GPU index was rejected instead of redirecting the job to a CPU.

# Protocol for the second accelerator
%%%
tag := "second"
%%%

The two-device comparison is pending. Choose the target architecture for each installed GPU and replace the example compiler targets below as needed. Record both the physical device identity and the ordinal. Two runtimes can expose the same silicon under different names.

```
nvcc -O3 -std=c++17 -arch=sm_80 --fmad=false --ftz=false \
  src/main.cpp src/cuda.cu -o bench-cuda
hipcc -O3 -std=c++17 --offload-arch=gfx90a \
  -fno-fast-math -ffp-contract=off \
  src/main.cpp src/hip.cpp -o bench-hip
```

## Match the experiment

Use the same commit, the three input files and the same integer references. Run the edge tests for each executable. Keep the 256-lane grouping, three warm-ups, five launches per case and 21 timed operations per launch. Keep copies and the synchronization boundary in the same interval.

```
python scripts/test_backend.py ./bench-cuda --device 0
python scripts/measure.py --backend cuda --exe ./bench-cuda \
  --device 0 --host "CPU, GPU, RAM, clocks, workload" \
  --flags "nvcc, sm_80, O3, fmad off, ftz off" --out node-a
```

For HIP use the HIP executable, backend `hip` and a distinct folder. Supply the actual options and machine details. Copy the result directories back to a common checkout and run `python scripts/audit.py node-a node-b --out pair.csv`. Compare both outputs with the same reference even if the devices agree with one another.

## Predeclare the interpretation

For every device and case report the field error, absolute and normalized sum errors, bit comparisons, signal decision and total time distribution. A failure to meet the 1% target is a scientific failure even when all implementations agree. Preserve differing buffers and classify the first discrepancy before tuning.

Repeat batches under comparable load and alternate run order where possible. If two systems use different host processors or links, their total times describe whole pipelines. A kernel-only claim would require additional device-side profiling.

# Three problems with worked answers
%%%
tag := "exercises"
%%%

## 1. Detect a wrapped row

Use a 2 by 3 grid whose only nonzero input is 8 in the last column of the first row. What should the first column of the second row contain? What is the exact total?

The first cell of the second row is three grid edges away from the impulse. It receives zero. Reading the previous flat address as its west neighbor would incorrectly supply 1. The impulse sits at a corner and contributes 4 to itself and 1 to each of its two in-grid neighbors. The total is 6.

## 2. Predict the last partial group

The 513 by 517 field produces 265,221 values. How many active lanes are in the last group on the first pass? How many output groups are needed on the second pass?

There are 1,036 full groups and five remaining values. The last group loads five values and 251 zeros. The next pass receives 1,037 partials and produces five values, which need one more pass. Returning early from an inactive lane inside a barrier-based reduction is unsafe. The lane must still reach each group barrier.

## 3. Choose a tolerance for a residual

Take a target of 16,384 ticks and a computed value of 12,288 ticks. Would an absolute tolerance of 5,000 ticks be sufficient to enforce a 1% signal requirement?

The discrepancy is 4,096 ticks, which passes the absolute test. One percent of the target is 163.84 ticks. Allowed integer discrepancies are at most 163 ticks. Relative to the signal the observed error is 25%. If the instrument noise floor is larger than the signal, report the signal as unresolved and justify a physically meaningful floor.

Run `python scripts/exercises.py` for all three calculations. To extend the experiment, move the impulse from the corner to an interior site and predict the new sum before running the code.

# Where the evidence ends
%%%
tag := "evidence"
%%%

## A testable next step

On two physical GPUs, hold each rounded field fixed. Sweep the group width over 64, 128 and 256 and run each tree with fixed pairing. The hypothesis is that the fixed-width runs match across the two targets under strict arithmetic, while at least one width change alters a scalar on the mixed or balanced case. A mismatch at a fixed width refutes the first claim. Identical outputs across all three widths on both cases refute the second. These extra device experiments remain open.

## Numerical background

[Nicholas J. Higham, 1993](https://doi.org/10.1137/0914050). The Accuracy of Floating Point Summation, SIAM Journal on Scientific Computing, 14(4), 783-799. The analysis of different addition orders motivates separating a fixed tree from an accuracy guarantee.

[NVIDIA, Floating Point and IEEE 754](https://docs.nvidia.com/cuda/floating-point/index.html). The discussion of rounding, operation order and contraction informs the arithmetic contract. The error budget and integer oracle in this study were derived for these particular fixtures.

[Al Awar and Singanaboina, 2026](https://developer.nvidia.com/blog/controlling-floating-point-determinism-in-nvidia-cccl/). Controlling Floating-Point Determinism in NVIDIA CCCL describes distinct guarantees for repeated runs and multiple GPUs. The present implementation uses explicit kernels. No CUB performance result is imported.

## Implementation references

[AMD, HIP C++ language extensions](https://rocm.docs.amd.com/projects/HIP/en/docs-7.0.0/how-to/hip_cpp_language_extensions.html) describes block synchronization and shared memory. [Khronos, OpenCL C specification](https://registry.khronos.org/OpenCL/specs/unified/html/OpenCL_C.html) defines work-group synchronization and floating-point controls. These specifications explain the programming rules. The compiler and driver versions actually used appear in the run records.

Sources consulted 29 December 2026. Timings are original local observations. The exact values, scalar replays and tolerance calculations are derived results. No multi-GPU measurements or projected speedups appear in this edition.
