# Can Exascale Algorithms Spend Less on Communication?

**[Read the 17-page PDF](pdf/Communication.pdf) · [Download the single-file Verso edition](https://raw.githubusercontent.com/AItoBit/programming-ai-cryptography-books/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/mpi-study/verso/Communication.html) · [Verso source](verso/Book.lean) · [C++ solver](src/solver.cpp) · [Python experiments](scripts/) · [Paired results](results/summary.csv)**

A Jacobi solver can exchange eight rows every eight iterations and recompute the rows next to each boundary. Does the time saved by starting fewer messages cover those repeated updates? We tested one conventional schedule and three wider ones. This is a companion research study for the matrix multiplication volume.

## Same grid, same precision

Two Linux guests ran one MPI rank each on one physical Windows host. Every solve used the same 64 × 64 system, a zero initial guess, binary64 arithmetic and a true relative infinity-norm residual threshold of `1e-8` checked every eight iterations. The [32 recorded solves](results/guest.csv) all reached `2.24727293405e-9`. Times are medians over eight paired trials per depth.

| Exchange depth | Sends | Payload bytes | Iterations | Stencil updates | Total solve time |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 (standard) | 220 | 104,720 | 88 | 360,448 | 211.900 ms |
| 2 | 132 | 104,720 | 88 | 366,080 | 129.956 ms |
| 4 | 88 | 104,720 | 88 | 377,344 | 140.240 ms |
| 8 | 66 | 104,720 | 88 | 399,872 | 95.365 ms |

Depth eight **cut sends by 70%**, increased stencil work by 10.94% and won all eight pairs. The ratio of median times is 2.22. The median of the eight within-trial ratios is 2.71, with a middle half of 2.03 to 5.53. CPU emulation and virtual networking contribute to the large spread. See the [two-guest procedure and transcript](replay/).

**When does it pay?** On the four-rank, 64 × 64 native repeat, depth eight won 20 of 20 pairs on TCP loopback (median 12.036 to 4.420 ms) and 4 of 20 on shared memory (0.477 to 0.539 ms). All of those solves exchanged 314,160 bytes. Start costs matter more for narrow rows and expensive transports. On an interior rank under the constant-rate model, depth `s > 1` beats one if effective startup exceeds `s × columns × seconds per cell update`. The fastest feasible depth can be smaller than eight.

**Scope.** The five measurements below use a single physical computer. No physical multi-host or exascale timing is claimed. [The 64 to 1,024 rank scenarios](results/projections.csv) are hypothetical, with inputs in the CSV and equations in the book. Every saved solve includes the residual exchange and tree maximum. The byte count is the aggregate MPI user payload, including two padded columns. Network headers and control packets are excluded.

## Reproduce the measurements

Use an MPI C++17 wrapper and Python 3.10 or later. The benchmark and analysis need only the Python standard library. In this directory, on Linux with MPICH or Open MPI, run the following.

```sh
mpicxx -O3 -std=c++17 -ffp-contract=off -DNDEBUG src/solver.cpp -o solver
python3 scripts/verify.py --exe ./solver
python3 scripts/run.py --exe ./solver --ranks 2 4 --grids 64x64 64x1024 --trials 16 --out new.csv
python3 scripts/verify.py --csv new.csv
python3 scripts/analyze.py new.csv --out new-report
python3 scripts/exercises.py
```

The executable accepts `ROWS COLS TRIALS [DUMP_PREFIX]`. Provide at least eight owned rows per rank. A trial runs all four schedules in balanced order following an untimed warm-up for each. An optional prefix saves each final grid once for numerical checks. Python's serial reference checks all entries, a separately computed residual and the first passing iteration on four small problems. The full-vector test passed for 9,996 entries on the recorded Windows build.

For a physical run, reserve two nodes with one task each. Use a shared working directory. This example assumes a Slurm installation compatible with the selected MPI build. Check scheduler placement and supply any required site plugin.

```sh
python3 scripts/run.py --exe ./solver --launcher "srun -N 2 -n {n} --ntasks-per-node=1" --ranks 2 --min-hosts 2 --grids 64x64 64x1024 32x4096 --trials 16 --out physical.csv
```

The placement check counts distinct MPI processor names. The two virtual guests also meet this condition. Use the scheduler allocation to document physical placement.

## Recorded series

All 1,504 timed solves appear in the raw files. The first native sweep ran during ordinary desktop activity including some compilation. Fresh four-rank jobs repeated two selected grids after compilation. All observations are retained. Trials in one launch may be correlated.

| Raw data | Ranks | Trials per depth and grid | Transport | Timed solves |
| --- | ---: | ---: | --- | ---: |
| [Shared memory](results/shm.csv) | 2, 4 | 16 | Intel MPI shared memory | 768 |
| [Loopback](results/tcp.csv) | 2, 4 | 16 | OFI TCP, loopback | 384 |
| [Shared repeat](results/shm_repeat.csv) | 4 | 20 | Shared memory | 160 |
| [TCP repeat](results/tcp_repeat.csv) | 4 | 20 | OFI TCP, loopback | 160 |
| [Virtual pair](results/guest.csv) | 2 | 8 | MPICH and UCX, two guest kernels | 32 |

The native build used Windows 11 Home 10.0.26300, an Intel Core i3-N305 (8 cores, 8 GiB), Python 3.12.14, Intel MPI 2021.20.0, libfabric 2.7.10 and Clang 23.1.8 from LLVM-MinGW 20261215. The build used `clang++ -O3 -std=c++17 -ffp-contract=off -DNDEBUG` with Intel MPI headers and `impi.lib`. To reproduce in a configured Intel MPI shell, use the following PowerShell commands. The launcher refuses to overwrite a result.

```powershell
$env:I_MPI_PIN = '1'
$env:I_MPI_PIN_DOMAIN = 'core'
$env:I_MPI_FABRICS = 'shm'
$launch = 'mpiexec.exe -localonly -n {n}'
python scripts/run.py --exe solver.exe --launcher $launch --out new/shm.csv
$env:I_MPI_FABRICS = 'ofi'
$env:I_MPI_OFI_PROVIDER = 'tcp'
$env:FI_TCP_IFACE = 'lo'
python scripts/run.py --exe solver.exe --launcher $launch --grids 64x64 64x1024 32x4096 --out new/tcp.csv
```

For each repeat use the same transport settings and `--ranks 4 --grids 64x64 64x1024 --trials 20` with a fresh filename. The [guest replay](replay/README.md) uses a separate Linux cross-build. The solve timer takes the maximum of rank-local elapsed times. It excludes setup, the start barrier, reporting, and optional solution export.

To recompute the archived summaries, run the following in a POSIX shell.

```sh
python3 scripts/analyze.py results/shm.csv results/tcp.csv results/shm_repeat.csv results/tcp_repeat.csv results/guest.csv --out replay-report
```

The analysis validates message counts, bytes, stencil updates and convergence before summarizing. [Build instructions for Verso and the PDF](verso/README.md) describe the pinned toolchain, the typesetting step and how to refresh a published result.
