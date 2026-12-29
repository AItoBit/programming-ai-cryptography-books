import VersoManual

open Verso.Genre Manual

#doc (Manual) "Can Exascale Algorithms Spend Less on Communication?" =>
%%%
authors := ["AItoBit"]
%%%

A controlled C++ and MPI experiment on the price of exchanging boundary data. Python provides an independent numerical reference, checks the traffic counts and computes paired timing summaries.

# What a wider message buys
%%%
tag := "question"
%%%

Two MPI ranks share a boundary in a grid. Each has just computed a new row that its neighbor needs. Would it be faster to send that row immediately, or send eight rows at once and let the neighbor repeat some arithmetic?

## The short answer

For the 64 by 64 problem, both schedules reach the same residual after 88 iterations. With two ranks, a depth of eight cuts the number of application sends from 220 to 66. Each solver still sends 104,720 bytes. The wider schedule earns its keep only if the time saved by starting fewer transfers exceeds the cost of repeated updates and any penalty for larger messages.

In a two-guest virtual cluster, depth eight cut median solve time from 211.900 to 95.365 ms. It won all eight pairs. On a four-rank shared-memory repeat the same depth lost 16 of 20 pairs. The deciding question is how expensive one exchange is relative to updating the borrowed rows.

## What the evidence covers

The comparison uses the same C++ stencil for all four depths. Every timing includes the final accuracy test. The experiments use one physical CPU. The native runs compare shared memory and TCP loopback. A second test puts one rank in each of two Linux guests, with separate kernels and a private virtual network.

The measured columns describe a small, shared machine. A separate strong-scaling exercise fixes a larger grid and varies an assumed startup time. No result here measures an exascale system. The word “exascale” motivates the question of what happens as work per rank shrinks.

[Study files](https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study) include all trials, including slow ones, and a launcher that can require distinct MPI processor names.

# A linear system with a stopping rule
%%%
tag := "jacobi"
%%%

Number the H rows and W columns from zero. Unknowns outside the rectangle are fixed at zero. At each interior grid point, take five times the center value and subtract the four nearest neighbors. Choose the right-hand side from a short integer pattern so that every rank can generate it, including any borrowed rows.

```
b(i,j)  = 1 + ((17i + 13j) mod 31) / 32
(Ax)ij  = 5xij - (north + south + west + east)
x(0)    = 0
x(k+1)  = (b + sum of neighbors at step k) / 5
```

Each update uses only the preceding iterate. Two arrays keep the old and new values distinct. Division by 32 gives exactly representable binary fractions. Across the timed grids the largest entry of b is 1.9375. The implementation computes that maximum from the actual grid during setup.

## Why the iteration converges

Call the update map J. If two grids differ by at most d everywhere, their neighbor sums differ by at most 4d. Applying J reduces the maximum difference to at most 4d/5. Repeated application therefore converges to a unique fixed point, which solves the stated system. The diagonal shift makes the contraction independent of grid size. This is a deliberate choice for a short, repeatable experiment.

## A check on the answer itself

Every eight iterations, refresh one boundary row, evaluate b minus Ax on all owned points and compute the global maximum absolute value. Divide by the maximum absolute entry of b. Stop at the first scheduled check with a relative residual at most `1e-8`. The gap between checks is identical at every depth.

For an error vector e, pick a point where its magnitude is largest. The center contributes five times that magnitude and its neighbors cancel at most four times it. Thus the maximum norm of the error cannot exceed the maximum norm of the residual. The stopping rule guarantees an absolute solution error of at most `1.9375e-8` on these grids in exact arithmetic, apart from rounding in the measured residual.

# Four steps across a boundary
%%%
tag := "halo"
%%%

Split the grid into horizontal slabs. A rank owns complete rows and caches a few rows from its neighbors. Those copies form its halo. Conventional Jacobi borrows one row on each internal side before every step. At depth s, each rank borrows s rows and performs s steps before exchanging again.

## Follow one edge

Imagine a rank whose first owned row is 10. With depth four, it receives rows 6 through 9 at the start of a block. The first step can update row 7 because row 6 is available. Updating row 6 would require row 5, which the rank never received. Each step consumes one row of that margin.

```
Stage       | First valid row | Rows repeated on this edge
Receive     | 6               | none
Step 1      | 7               | 7, 8, 9
Step 2      | 8               | 8, 9
Step 3      | 9               | 9
Step 4      | 10              | none
```

## Why the owned values agree

Assume that all owned rows agree with serial Jacobi at the beginning of the block. Exchange makes the expanded interval correct. After j steps, each point at least j rows inside the borrowed boundary has all four inputs in the preceding valid region. The identical update makes that point correct too. Induction leaves exactly the owned interval valid after s steps. The fixed outer boundaries always provide zeros.

The proof depends on updating borrowed rows with their own right-hand sides. Freezing them for four steps changes the iteration. A slab must also contain at least s owned rows, since one neighbor must be able to supply the whole margin.

# Inside the MPI solver
%%%
tag := "mpi"
%%%

For P ranks, the program distributes the first H modulo P extra rows one per rank, beginning at rank zero. Rank r starts at row `r floor(H/P) + min(r, H mod P)`. This keeps adjacent slabs contiguous even when the division has a remainder. There is no horizontal partition and no corner traffic.

```
begin with zero solution arrays
repeat
    do 8/s blocks
        post receives, post sends, wait for all
        for j = 1 through s
            extend owned rows by s-j on each internal side
            compute new values throughout that interval
            swap the old and new arrays
    exchange one row and evaluate the true residual
    send maxima up the tree and the answer back down
until the relative residual passes
```

## Buffer lifetime and memory

An MPI send describes s contiguous rows of stride W + 2. The first and last column are fixed zeros, included in the payload to avoid packing. The two directions use distinct tags. The sender waits for completion before either buffer can be reused. Computation and communication do not overlap in this implementation.

A rank with h rows stores two solution arrays and the right-hand side. Together they occupy `24(h + 2s)(W + 2)` bytes, excluding allocator and MPI overhead. For h = 16 and W = 64 this rises from 28,512 to 50,688 bytes between depths one and eight. Wider halos can change which data fit in cache.

## Counting the global decision

For each residual check, children send one double to their parent in a binary tree. The global maximum then travels back to every child. There are P minus one edges and two traversals. This explicit reduction lets us count every payload, at the price of giving up a vendor-tuned collective. A production comparison should measure that alternative too.

[Read the C++ implementation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study/src/solver.cpp). The functions `exchange`, `advance`, `measure` and `tree_max` correspond to the four parts of a solve.

# Where the messages go
%%%
tag := "messages"
%%%

Let K be the number of Jacobi steps, C = K/8 the number of checks and D = 2(P - 1) the number of directed internal faces. Let R = 8(W + 2) bytes be the size of a padded row. One application send counts once, at its sender. Adding receives would count each transfer twice.

```
Operation       | Sends    | Payload bytes
Step halos      | DK/s     | DKR
Residual halos  | DC       | DCR
Tree maximum    | DC       | 8DC
Whole solve     | D(K/s+2C)| D((K+C)R+8C)
```

Depth s divides the number of step exchanges by s and multiplies the size of each by s. Diagnostics stay unchanged. In this decomposition, payload bytes are therefore independent of s. Packet headers, acknowledgments, retransmissions, MPI control traffic and memory copies are outside this accounting.

## A two-rank ledger for 64 by 64

At K = 88 there are 11 checks and R is 528 bytes. The baseline sends 176 step messages, 22 residual rows and 22 scalar maxima. At depth eight it sends 22 of each. The three payloads are 92,928, 11,616 and 176 bytes respectively.

```
Depth | Step sends | Check sends | Total | Bytes   | Extra updates
1     | 176        | 44          | 220   | 104,720 | 0
2     | 88         | 44          | 132   | 104,720 | 5,632
4     | 44         | 44          | 88    | 104,720 | 16,896
8     | 22         | 44          | 66    | 104,720 | 39,424
```

Each face repeats `W s(s - 1)/2` cell updates per block. Over K/s blocks that contributes `K(P - 1)(s - 1)W` extra updates globally. Divide by KHW to see the extra fraction. For two ranks on this grid it is 10.94% at depth eight. With four ranks the same grid pays 32.81%.

# How the experiment was run
%%%
tag := "design"
%%%

A solve begins with the same zero arrays and the same generated right-hand side at every depth. All runs use double precision. Each MPI job warms up every depth once, then executes paired trials. Every trial includes all four depths. The order rotates through a balanced four-trial cycle.

```
Trial in cycle | First | Second | Third | Fourth
1              | 1     | 2      | 8     | 4
2              | 2     | 4      | 1     | 8
3              | 4     | 8      | 2     | 1
4              | 8     | 1      | 4     | 2
```

## What the timer includes

Each rank takes its own `MPI_Wtime` reading after a launch barrier and another after the successful check. The reported solve time is the largest rank-local elapsed interval. It includes all stencil work, waiting, counter increments, residual evaluations and their communications. It excludes MPI startup, allocation, initial normalization, the start barrier, aggregation of statistics, file output and teardown. Clock offsets between hosts cancel within each interval.

## How to read a paired result

Divide the baseline time in a trial by the candidate time in that same trial. Above one favors the candidate. We report the median of these ratios, the middle half by inclusive quartiles and the number of strict wins. The median ratio can differ from the quotient of the two median times. The quartiles describe spread within a run. They are not confidence limits across machines.

A result with the entire middle half above one is a candidate for replication. A range that crosses one calls for more evidence. No observation is dropped. Trials share an MPI launch and may be correlated. Background scheduling, frequency and memory pressure were uncontrolled.

## Independent numerical check

A serial Python reference checks C++ solutions on four grids using one to four MPI ranks, including uneven slabs and a one-column case. It compares every dumped entry, recomputes the residual and checks the first passing iteration. All 9,996 values across 16 solutions passed at absolute comparison tolerance `2e-14`. A separate audit recomputes all traffic and work counts for every saved trial.

# Shared memory on one CPU
%%%
tag := "memory"
%%%

The native runs used an Intel Core i3-N305 (eight cores, 8 GiB RAM), Windows 11, Intel MPI 2021.20.0 and Clang 23.1.8. Each rank was pinned to one core. The shared-memory series below uses 16 paired trials per grid and rank count. The table gives medians in milliseconds for the full solve. Each row used 88 steps. Bytes count all ranks and all checks at any depth.

```
P | Grid      | s = 1   | s = 2   | s = 4   | s = 8   | Bytes
2 | 64 x 64   | 2.956   | 1.374   | 1.425   | 1.598   | 104,720
2 | 64 x 256  | 19.523  | 14.316  | 21.841  | 7.101   | 408,848
2 | 64 x 1024 | 32.570  | 21.488  | 28.295  | 31.860  | 1,625,360
2 | 64 x 4096 | 682.954 | 626.877 | 655.936 | 658.808 | 6,491,408
2 | 32 x 4096 | 291.957 | 347.050 | 252.533 | 417.245 | 6,491,408
2 | 512 x 512 | 560.962 | 479.895 | 468.048 | 391.954 | 814,352
4 | 64 x 64   | 0.574   | 0.581   | 0.543   | 0.662   | 314,160
4 | 64 x 256  | 2.019   | 1.681   | 1.736   | 2.011   | 1,226,544
4 | 64 x 1024 | 7.674   | 7.814   | 9.278   | 10.830  | 4,876,080
4 | 64 x 4096 | 135.023 | 132.157 | 147.715 | 233.675 | 19,474,224
4 | 32 x 4096 | 92.008  | 272.585 | 162.064 | 209.919 | 19,474,224
4 | 512 x 512 | 84.995  | 64.827  | 56.905  | 54.757  | 2,443,056
```

## Read across a row

At two ranks the send counts are 220, 132, 88 and 66. At four ranks they are 660, 396, 264 and 198. Every depth in the same row has the same final residual. Across grids the values range from `2.1883e-9` to `2.2473e-9`. The first column is the number of ranks, and the grid is rows by columns.

On four ranks and 64 by 1,024, depth eight won just 3 of 16 pairs. The paired ratio was 0.674 with a middle half from 0.456 to 0.854. Even though it avoided 462 sends, it repeated 1,892,352 updates. On 32 by 4,096 each slab is only eight rows tall, so depth eight adds 65.625% to the global stencil work.

## Limits of this sweep

The machine was in ordinary use. A toolchain build overlapped part of the initial sweep and the timings show substantial variability. Comparing absolute times between successive rank counts would conflate load and scaling. The useful contrasts are within a trial. A separate repeat tests how much the conclusions depend on this session.

# A second transport on the same host
%%%
tag := "loopback"
%%%

For this run Intel MPI used its OFI path with the TCP provider on the loopback interface. The messages went through a different software stack on the same CPU. No packet crossed a physical network. All six rows contain 16 paired trials per depth, with the same 88 steps and relative residuals as the corresponding shared-memory cases. Times are median milliseconds.

```
P | Grid      | s = 1   | s = 2   | s = 4   | s = 8   | Bytes
2 | 64 x 64   | 10.269  | 5.707   | 3.301   | 2.880   | 104,720
2 | 64 x 1024 | 31.265  | 23.821  | 33.605  | 52.968  | 1,625,360
2 | 32 x 4096 | 183.308 | 153.801 | 109.639 | 128.488 | 6,491,408
4 | 64 x 64   | 14.010  | 8.523   | 5.810   | 4.726   | 314,160
4 | 64 x 1024 | 49.021  | 20.912  | 25.830  | 22.684  | 4,876,080
4 | 32 x 4096 | 400.566 | 289.532 | 227.031 | 276.720 | 19,474,224
```

## A case that repays the arithmetic

On 64 by 64 with two ranks, depth eight won 15 of 16 pairs. The median paired ratio was 2.659. At four ranks it won 13 of 16 pairs and the ratio was 3.127. Fewer starts are a plausible explanation on a path with substantial per-message overhead. The experiment does not isolate latency from other effects such as buffering or scheduling.

## A case without a clear winner

Keep two ranks and 64 rows, then increase the row width to 1,024. The extra update count rises sixteenfold. The number of avoided sends stays at 154. At depth eight the paired ratio falls to 0.896, with a middle half of 0.615 to 1.521 and seven wins. This run cannot locate a sharp crossover width.

The 64 by 64 case with four ranks gave a paired ratio of 0.923 on shared memory. Its middle half straddled one. Choosing a block size on the basis of the message count alone would miss this transport dependence.

# Does the result repeat?
%%%
tag := "repeat"
%%%

We selected two four-rank grids from the initial sweep and repeated both paths in fresh MPI jobs after the compiler build had finished. There were 20 new trials per combination. The baseline and depth-eight times are separate medians. The ratio and middle half summarize paired baseline time divided by depth-eight time.

```
Path   | Grid      | Base ms | s=8 ms | Ratio | Middle half    | Wins
Shared | 64 x 64   | 0.477   | 0.539  | 0.919 | 0.660 to 0.963 | 4/20
Shared | 64 x 1024 | 28.419  | 27.040 | 0.997 | 0.711 to 1.313 | 10/20
TCP    | 64 x 64   | 12.036  | 4.420  | 2.881 | 2.753 to 3.094 | 20/20
TCP    | 64 x 1024 | 16.752  | 13.137 | 1.317 | 0.695 to 1.526 | 14/20
```

## The same problem, two outcomes

On 64 by 64, depth eight maintained a large advantage on TCP loopback. It won all 20 pairs. On shared memory it lost 16 of the 20. Every comparison involved 88 steps, 314,160 payload bytes and a residual of `2.24727e-9`. The conventional solver sent 660 messages. Depth eight sent 198 and repeated 118,272 stencil updates.

## Why a small block may be preferable

Depth two on the same shared-memory grid won 15 of 20 pairs, with a median paired ratio of 1.074. It removes 40% of the sends at a cost of 4.69% extra stencil work. Depth eight removes 70% of the sends but requires 32.81% extra work. When each exchange is inexpensive, those last few avoided rounds are harder to justify.

## What did not repeat

The initial shared-memory loss at width 1,024 weakened to a near tie. On that grid, TCP loopback at depth four won 16 of 20 pairs and had a median paired ratio of 1.394. These are selected follow-ups on a busy machine. Quantifying one universal crossover from these data would overstate the evidence. Keep the per-launch records when making a decision.

# A small virtual cluster
%%%
tag := "guests"
%%%

Two Linux guests on the same physical host each ran one MPI rank. Each guest had its own Debian kernel, one emulated CPU and 256 MiB of RAM. A private virtual Ethernet link connected the two guests. The solver reported two distinct MPI processor names. This run exercises a real cross-kernel exchange under emulation.

## Eight paired trials on 64 by 64

```
Depth | Sends | Bytes   | Steps | Updates | ms      | Ratio | Wins
1     | 220   | 104,720 | 88    | 360,448 | 211.900 | 1.000 | base
2     | 132   | 104,720 | 88    | 366,080 | 129.956 | 1.731 | 7/8
4     | 88    | 104,720 | 88    | 377,344 | 140.240 | 1.824 | 7/8
8     | 66    | 104,720 | 88    | 399,872 | 95.365  | 2.709 | 8/8
```

All 32 timed solves reached the same relative residual of `2.24727293405e-9` after 11 checks. The ms column gives median total solve time. The ratio is the median of the within-trial speedups relative to depth one. Depth eight took less time in every pair while repeating 39,424 cell updates.

## How stable was the result?

Depth eight had a middle half of 88.90 to 119.05 ms. For the baseline it was 199.10 to 1,007.04 ms. The middle half of the paired ratios was 2.030 to 5.532. The ratio of the two time medians is 2.222, whereas the paired median is 2.709. The two statistics answer different questions and the large spread matters.

## What this cluster can establish

The guests used QEMU 11.2.0 in TCG mode and Linux 6.1.0-50-cloud-amd64. MPICH 4.0.2 used UCX 1.13.1 over TCP on the guest Ethernet interfaces. The virtual NICs were linked by a socket on the host. Zig 0.13.0 compiled the same C++17 source at `-O3` with floating-point contraction disabled.

The host schedules both guests and emulates their instructions. Delays include emulation and virtual networking. The comparison tests the two algorithms in this environment. It supplies no physical interconnect latency estimate. [Inspect the trials](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study/results/guest.csv) or repeat the experiment on separate machines.

# The break-even inequality
%%%
tag := "threshold"
%%%

Model a rank with two neighbors and h owned rows. Write a for the effective startup time of a halo round and B for the effective rate of the two outgoing messages together. Let g be the time to update one cell. Assume equal slabs, one startup for the concurrent messages, fixed B, constant g and no communication overlap with useful work. The diagnostics have the same cost at both depths.

```
Step traffic per round        a + 2sR/B
Rounds saved                  K(1 - 1/s)
Repeated cells on this rank   K(s - 1)W
Predicted T1 minus Ts         K(1 - 1/s)a - K(s - 1)Wg
```

For s greater than one the candidate wins against the baseline when `a > sWg`. The bandwidth term cancels because the byte volume is fixed. A two-rank job has just one neighbor per rank. Halving the repeated cells halves that threshold. Unequal slabs require comparing the slowest rank of each schedule.

## Depth eight versus the best depth

For an interior rank with W = 256 and g = 1 ns per cell, depth eight beats one above 2.048 microseconds. Selecting the fastest depth asks a different question. For a move from s to 2s, the savings per iteration are a/(2s), while the incremental repeated work costs sWg. The move pays only above `2s²Wg`.

```
Move    | Effective startup needed at W = 256 and g = 1 ns
1 to 2  | 0.512 microseconds
2 to 4  | 2.048 microseconds
4 to 8  | 8.192 microseconds
```

At a startup of 5 microseconds the model favors four over eight, even though eight beats one. If a larger message switches transport protocol, measure its actual exchange time instead of canceling bandwidth. Compare the time for s thin exchanges with one wide exchange plus the measured extra stencil cost.

# What changes at 1,024 ranks?
%%%
tag := "scaling"
%%%

These are hypothetical strong-scaling calculations. Fix an 8,192 by 256 grid, assume 88 steps, split it evenly and give each rank two neighbors on the critical path. Use 5 decimal GB/s, 1 ns per stencil cell and 2 ns per residual cell. The two startup times below are assumptions. None of these parameters is fitted to the desktop measurements.

```
h = 8192/P                 C = 11          R = 2064 bytes
Stencil  = K W (h + s - 1) g
Halos    = (K/s) (a + 2sR/B)
Checks   = C (h W g_check + a + 2R/B)
Tree     = 4 C ceil(log2 P) (a + 8/B)
```

The tree allowance serializes two child transfers in each direction per level. It is a simple budget for the explicit binary tree. Other schedules, congestion and optimized collectives can change it. The total is the sum of the four lines. Times below are projected milliseconds, with a in microseconds.

```
a   | Ranks | s = 1 | s = 2 | s = 4 | s = 8 | Bytes
0.5 | 64    | 3.868 | 3.869 | 3.903 | 3.987 | 25,757,424
0.5 | 256   | 1.209 | 1.209 | 1.244 | 1.328 | 104,256,240
0.5 | 1024  | 0.577 | 0.578 | 0.612 | 0.696 | 418,251,504
5.0 | 64    | 5.502 | 5.304 | 5.239 | 5.274 | 25,757,424
5.0 | 256   | 3.238 | 3.041 | 2.976 | 3.011 | 104,256,240
5.0 | 1024  | 3.003 | 2.805 | 2.740 | 2.775 | 418,251,504
```

## Why the gains level off

At 1,024 ranks there are eight owned rows per rank. Depth eight reduces total sends from 225,060 to 67,518 at an unchanged 418,251,504 bytes. With a = 5 microseconds, the tree term alone costs 2.201 ms, shared by both schedules. It limits the improvement obtainable by changing halos. At a = 0.5 microseconds the extra arithmetic makes depth eight slower.

The strong-scaling series ends here because fewer than eight rows per rank would break the one-neighbor borrowing rule. Topology, memory placement, interference, two-dimensional partitions and hardware collective offload all require new measurements before predicting a particular machine.

# Reproduce a solve
%%%
tag := "lab"
%%%

Start in the study directory with a C++17 compiler, an MPI implementation and Python 3.10 or later. The solver uses the C MPI interface. The following commands use an MPI compiler wrapper and a POSIX shell. Build without unsafe reassociation and with floating-point contraction disabled. Keep all ranks on compatible arithmetic settings.

```
mpicxx -O3 -std=c++17 -ffp-contract=off -DNDEBUG \
  src/solver.cpp -o solver
python3 scripts/verify.py --exe ./solver
mpiexec -n 2 ./solver 64 64 16 > trial.csv
python3 scripts/verify.py --csv trial.csv
python3 scripts/analyze.py trial.csv --out replay
```

The first check launches one through four ranks and compares complete small solutions with serial Python. The second checks the saved counts and convergence records. The analysis writes measured summaries and model scenarios to separate files. Use a fresh output directory to preserve the archived experiment.

## On a physical cluster

Reserve two nodes with one MPI task per node and put the executable on a shared path. In a compatible Slurm allocation, run the following command. The site may require a particular MPI plugin. The job fails if it sees fewer than two distinct MPI processor names. Confirm the scheduler placement too, because virtual machines can also report distinct names.

```
python3 scripts/run.py --exe ./solver --ranks 2 \
  --launcher "srun -N 2 -n {n} --ntasks-per-node=1" \
  --min-hosts 2 --grids 64x64 64x1024 32x4096 \
  --trials 16 --out physical.csv
```

Record the interconnect, ranks per node, affinity, compiler, MPI library, message protocol and job placement. Repeat whole launches on different allocations. Report per-allocation results before pooling them. Verify the tolerance and identical iterations before calculating speedups.

[Reproduction notes](https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study) give the native Windows settings and the locations of the raw records.

# Three investigations with solutions
%%%
tag := "exercises"
%%%

## 1. Count a diagnostic you cannot remove

At four ranks on 64 by 64, what fraction of all depth-eight messages could be removed by a hypothetical scheme that makes step exchanges free but leaves the same checks?

There are 66 step sends, 66 residual-row sends and 66 scalar sends. The removable fraction is 66/198, or one third. The diagnostic exchange and reduction already account for two thirds of the messages. Their byte share is smaller because each tree message is just eight bytes.

## 2. Find the best legal depth

An interior rank has 16 rows of width 256. Take an effective startup of 5 microseconds and an update cost of 1 ns. Which depth has the smallest variable time per iteration among 1, 2, 4 and 8?

Drop the common terms and evaluate `a/s + (s - 1)Wg`. The costs in microseconds are 5.000, 2.756, 2.018 and 2.417. Four wins. The eight-row message saves another 0.625 microseconds of startup per iteration but adds 1.024 microseconds of repeated work.

## 3. Detect an unfair comparison

Suppose the baseline checks after every step and stops at step 81. The candidate checks every eight steps and stops at 88. Can one attribute a timing difference to the halo schedule alone?

No. The two runs pay for different amounts of stencil work and perform different numbers of checks. Repeat both with the same check interval and report the actual residuals. For a secondary study of monitoring frequency, vary that interval at fixed halo depth and report both time to tolerance and any overshoot in steps.

Run `python3 scripts/exercises.py` to reproduce the calculations and check the comparison rule.

# What to test next
%%%
tag := "references"
%%%

## A falsifiable follow-up

On a reserved physical pair of nodes, sweep widths 64, 128, 256, 512 and 1,024 at 64 rows. Measure one-row and eight-row round times separately, then time the redundant stencil rows without communication. Use one launch to predict the sign of the time difference for each width. Test those predictions on independent launches.

Reject the constant-rate model for a width if its predicted sign disagrees with the middle half of paired ratios in three independent allocations. Record the MPI protocol and cache behavior before proposing a new explanation. An interval spanning one is inconclusive under this rule. This is a proposed experiment.

## Sources and scope

[Demmel, Hoemmen, Mohiyuddin and Yelick, 2007](https://www2.eecs.berkeley.edu/Pubs/TechRpts/2007/EECS-2007-123.html). Avoiding Communication in Computing Krylov Subspaces. UC Berkeley report UCB/EECS-2007-123. The report develops communication costs and redundant computation for sparse matrix powers. This study applies related dependency reasoning to stationary Jacobi.

[Alhubail and Wang, 2015](https://arxiv.org/abs/1504.01380). The swept rule for breaking the latency barrier in time advancing PDEs. The swept schedule reorganizes space and time to avoid redundant work. The simpler overlapping slabs studied here explicitly repeat work.

[MPI Forum, MPI 4.1, 2023](https://www.mpi-forum.org/docs/mpi-4.1/mpi41-report.pdf). See point-to-point communication and the timing routines, especially `MPI_Wtime`. The program takes local differences and reduces elapsed intervals so it requires no common timestamp origin.

Sources consulted 29 December 2026. The timings and raw data are original to this study. The mathematical model is illustrative. The virtual environment and desktop measurements do not establish performance on physical compute nodes.
