# 32M · Numerical Solvers Across Many Cores

How much does parallelism buy when each time step must exchange two short rows? We solve the heat equation on a unit square, first in [standalone Fortran](src/serial.f90), then with [MPI slabs](src/parallel.f90). An independent [Julia program](verify.jl) checks the complete final field against two known solutions. This experiment measures one Windows computer with shared-memory MPI.

## Equations and stability

The diffusivity is one. The four walls have temperature zero. The initial field is sin(πx) sin(πy). We divide both dimensions into N intervals of width h = 1/N. At time T = 1/128, the exact solution is the initial field multiplied by exp(−π²/64). This follows by differentiating the sine product twice in each spatial direction.

Use forward Euler with Δt = h²/8 and the five-point central difference. For N divisible by four, N²/16 steps reach T exactly. The [common stepping routine](src/heat.f90) replaces each interior point by half its old value plus one eighth of each of its four neighbors. These coefficients are nonnegative and sum to one. Applied to a difference between two solutions, this weighted average cannot increase the maximum norm. The zero boundary is preserved.

For the initial sine mode, each pair of opposing neighbors sums to 2 cos(π/N) times the center. One step therefore scales the mode by (1 + cos(π/N))/2 = cos²(π/(2N)). Repeating that factor gives the exact discrete trajectory in real arithmetic. Comparing against this second reference distinguishes a solver bug from the discretization error of the differential equation. This single mode cannot test all input patterns.

## Refinement study

All rows compare the full field at T = 1/128 against the analytic solution. The discrete L2 norm is h times the square root of the sum of squared cell errors. The last column gives the log-base-two ratio of successive maximum errors. [Full precision data](results/errors.csv) also give the maximum discrepancy from the discrete trajectory.

| N | Steps | Max error | Grid L2 error | Order |
| ---: | ---: | ---: | ---: | ---: |
| 32 | 64 | 5.311294e-5 | 2.655647e-5 | — |
| 64 | 256 | 1.327214e-5 | 6.636072e-6 | 2.000662 |
| 128 | 1,024 | 3.317655e-6 | 1.658828e-6 | 2.000165 |
| 256 | 4,096 | 8.293901e-7 | 4.146950e-7 | 2.000041 |

Halving h reduces the maximum error by almost four. Forward Euler is first order in time, but Δt decreases as h² in these runs. The central difference is second order in space. This experiment refines both together. All four errors against the discrete trajectory were below 2.36e-13, within the explicit 2e-12 test tolerance.

## Work distribution and communication

Give the first (N−1) modulo P ranks one extra interior row each. The first Fortran subscript runs across x, so an interior row of N−1 doubles is contiguous. The thin [C adapter](src/mpi_adapter.c) uses the MPI C interface from Fortran via ISO C binding. This avoids depending on compiler-specific Fortran MPI modules. Each rank posts receives and sends to existing neighbors, waits for every request, updates its owned rows and swaps buffers. A single gather after all measurements saves the final field.

At N = 128 and 1,024 steps, each rank boundary contributes two messages per step of 127 doubles each. The program therefore sends 2,048 messages and 2,080,768 payload bytes with two ranks, or 6,144 and 6,242,304 with four. Counts exclude observations, output, launch and protocol overhead.

## Fixed-grid timings

These are milliseconds on one Intel Core i3-N305 with eight cores and 8 GiB RAM, Windows 11 Home 10.0.26300. The builds used GNU Fortran and GCC 16.2.0 (MSYS2 UCRT64), Intel MPI 2021.20.0 with shared memory and one core per rank, Python 3.12.14 and Julia 1.11.9. The desktop was shared, and system clocks and background load were uncontrolled.

| Solver | Compute | Exchange | Median total | Total Q1 to Q3 |
| --- | ---: | ---: | ---: | ---: |
| Sequential | 21.2133 | 0.0000 | 21.2133 | 19.5851 to 24.0891 |
| MPI, 1 rank | 21.2351 | 0.0000 | 21.2351 | 18.8414 to 22.5975 |
| MPI, 2 ranks | 8.9770 | 7.4785 | 16.4555 | 14.7325 to 17.9640 |
| MPI, 4 ranks | 23.6608 | 5.1185 | 28.7793 | 12.2244 to 35.4615 |

The [raw data](results/rank_times.csv) contain 72 rank records. Each solver configuration performed one complete warm-up and nine timed integrations. The trial time is the largest rank-local elapsed interval. The table selects the trial with the median total and shows the **same rank and trial** for both components. Each row therefore adds up. The [full timing file](results/timing.csv) also lists the separate medians of each component and the quartiles of the totals (third and seventh sorted observations). P = 0 designates the standalone sequential run.

Sequential timing uses a 64-bit Fortran system clock for the whole loop. MPI starts each local wall timer after a barrier. Adjacent MPI clock readings partition the loop into edge exchange including waits and stencil work including pointer swaps. Loop and timer overhead are included. Startup, allocation, initialization, start barrier, rank reporting, final gather and file I/O are excluded. The repeated measurements share one process launch per configuration.

Two ranks gave the smallest median in this session. Four ranks had a broad spread, and some ranks waited for delayed peers. In the selected four-rank trial, rank zero spent 23.66 ms computing, while rank three spent 23.81 ms in communication including waits. The component medians over all four-rank trials were 5.60 and 6.74 ms. Independent medians need not add to the median total. The observed variability rules out a general scaling claim.

## Reproduce

The archived numerical check needs only Julia 1.11.9 with its standard libraries. The script verifies field hashes, all boundaries, discrete-mode error, convergence order and the timing summaries. Executing the check twice on the archived data reproduced the same CSV summaries.

```sh
julia --startup-file=no verify.jl results
```

On Linux with GNU Fortran and an MPI installation that provides a compatible Fortran compiler wrapper, run the commands below from this directory. The output directory must be new. The scripts assume little-endian binary64 fields. Use a shared path when running across nodes.

```sh
mkdir build
gfortran -std=f2008 -O3 -ffp-contract=off -fno-fast-math -Jbuild \
  src/heat.f90 src/serial.f90 -o build/serial
mpicc -std=c11 -O3 -c src/mpi_adapter.c -o build/mpi_adapter.o
mpifort -std=f2008 -O3 -ffp-contract=off -fno-fast-math -Jbuild \
  src/heat.f90 src/parallel.f90 build/mpi_adapter.o -o build/parallel
python3 run.py --serial build/serial --parallel build/parallel --out fresh
julia --startup-file=no verify.jl fresh
```

For the recorded Windows configuration, open a PowerShell session with GNU Fortran, GCC, Julia, Python and Intel MPI on the process path. Set the following paths to the SDK header directory, its x64 import library and the MSYS2 UCRT64 toolchain root. The included [build script](build.ps1) provides the exact compiler switches.

```powershell
./build.ps1 -MpiInclude $MpiInclude -MpiLib $MpiLib -Sysroot $Ucrt64
$env:I_MPI_FABRICS = 'shm'
$env:I_MPI_PIN = '1'
$env:I_MPI_PIN_DOMAIN = 'core'
python run.py --serial build/serial.exe --parallel build/parallel.exe --localonly --out fresh
julia --startup-file=no verify.jl fresh
```

The launcher checks every serial and MPI final field, including N = 4 with three ranks (one interior row each) and N = 20 with three ranks (uneven slabs and an odd step count). All eight parallel final buffers matched their sequential counterparts byte for byte. We retain one copy per grid and the [14 launch hashes](results/fields.csv). Only the final field of each launch is saved. Other compilers or math libraries may change the last bits, so the numerical tests remain relevant.

## Sources

The [MIT 18.336 lecture on von Neumann stability](https://ocw.mit.edu/courses/18-336-numerical-methods-for-partial-differential-equations-spring-2009/c7c12accea163007923288875bb42604_MIT18_336S09_lec14.pdf) develops the heat-equation stability analysis. The [MPI 4.1 standard](https://www.mpi-forum.org/docs/mpi-4.1/mpi41-report.pdf) specifies nonblocking communication, completion, gathering and local clock semantics. Both references were consulted on 29 December 2026. All timings were measured locally.
