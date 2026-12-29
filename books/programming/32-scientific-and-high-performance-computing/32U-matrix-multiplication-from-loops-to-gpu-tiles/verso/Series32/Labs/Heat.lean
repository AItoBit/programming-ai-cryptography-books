import VersoManual

open Verso.Genre Manual

#doc (Manual) "Numerical Solvers Across Many Cores" =>
%%%
authors := ["AItoBit"]
%%%

32M   /   Five worked exercises in diffusion. Start with a single Fortran solver, distribute its rows with MPI and use Julia and Lean to distinguish numerical error, missing data and waiting time.

# How far can one time step go?
%%%
tag := "part-01"
%%%

A metal plate occupies the unit square. Its edges stay at zero temperature, its diffusivity is one and its initial temperature is sin(πx) sin(πy). Use N equal intervals per side and let h = 1/N. Start with the [serial program](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/src/serial.f90).

## Exercise 1 · Choose a stable step

The central difference for each second derivative subtracts twice the center from two neighbors and divides by h². Forward Euler adds the two differences times Δt to the old center. With r = Δt/h², the [Fortran routine](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/src/heat.f90) reads one array and writes another.

```
v(i,j)=(1.0_dp-4.0_dp*r)*u(i,j) + &
       r*((u(i-1,j)+u(i+1,j)) + (u(i,j-1)+u(i,j+1)))
```

For which positive r must an update stay between the smallest and largest inputs? The neighbor weights are positive and all weights sum to one. The center requires r at most one quarter. Above that threshold, a unit center surrounded by zeros becomes negative in one step.

## Worked check at N = 128

Choose r = 1/8. The step lasts 1/131072, so 1,024 steps reach time 1/128. In exact arithmetic, [the Lean maximum principle](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Halos.lean) iterates the bound for any interval containing zero. Each step multiplies the common denominator by eight. Compare this argument with the [Fourier stability analysis](https://ocw.mit.edu/courses/18-336-numerical-methods-for-partial-differential-equations-spring-2009/c7c12accea163007923288875bb42604_MIT18_336S09_lec14.pdf).

# What does the error measure?
%%%
tag := "part-02"
%%%

At N = 128, the largest error is about three millionths. Could a wrong MPI exchange explain it? First test the serial field against two analytical predictions.

## Exercise 2 · Predict the decay twice

Twice differentiating the sine product in each coordinate gives a Laplacian of −2π² times the field. The continuum amplitude at time 1/128 is exp(−π²/64).

For the difference equation, each opposing pair sums to twice the center times cos(π/N). Inserting both pairs gives a multiplier of (1 + cos(π/N))/2 per step. Raise this multiplier to N²/16. The [Julia check](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/verify.jl) compares every stored cell with each prediction.

```
N | Steps | Continuum error | Discrete defect | Order
32 | 64 | 5.311294e-5 | 1.33e-15 | —
64 | 256 | 1.327214e-5 | 1.33e-14 | 2.000662
128 | 1024 | 3.317655e-6 | 6.66e-14 | 2.000165
256 | 4096 | 8.293901e-7 | 2.36e-13 | 2.000041
```

## Interpret the two columns

The [maximum errors](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/results/errors.csv) against the continuum fall by about four with each doubling. The base-two logarithm of the ratio approaches two because halving h quarters Δt. The much smaller discrete defects pass the 2e-12 tolerance. Discretization accounts for the observed error on this mode. A symmetric input can still conceal reversed coordinates.

# Which rows cross an interface?
%%%
tag := "part-03"
%%%

Fortran stores the first index contiguously. Keep each horizontal row intact. Give a rank a consecutive group of interior rows and a temporary copy of the adjacent row on either side. These copies are its halo.

## Exercise 3 · Account for every byte

Split 127 interior rows among four ranks. Division gives 31 rows apiece with three left over. Award one extra row to each of the first three ranks. Row numbers below start at one.

```
Rank | Owned rows | Receive from rows | Sends per step
0 | 1–32 | 33 | 1
1 | 33–64 | 32 and 65 | 2
2 | 65–96 | 64 and 97 | 2
3 | 97–127 | 96 | 1
```

The outer walls stay zero. Each send carries 127 binary64 values, or 1,016 bytes. In 1,024 steps the six sends per step yield 6,144 messages and 6,242,304 payload bytes. The [Lean count](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Heat.lean) excludes protocol headers and the final gather.

## Check the implementation

The [MPI adapter](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/src/mpi_adapter.c) posts receives and sends, then waits for completion before the [parallel loop](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/src/parallel.f90) reads the halo. The [MPI standard](https://www.mpi-forum.org/docs/mpi-4.1/mpi41-report.pdf) describes request completion. Compare the [field hashes](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/results/fields.csv) for three ranks at N = 4 and N = 20. Both match serial execution, testing one-row and uneven partitions respectively.

# Could we skip the next exchange?
%%%
tag := "part-04"
%%%

Suppose a rank owns rows 33 through 64. It needs two successive updates before it can receive again. What must it import, and which temporary values must it recompute?

## Exercise 4 · Draw the dependency region

A first update of row 32 reads row 31. A second update of row 33 reads the updated row 32. Trace the dependency at the other end and keep every column.

```
Time level | Rows known correct | Number of rows
0 | 31–66 | 36
1 | 32–65 | 34
2 | 33–64 | 32
```

The first step updates two extra rows. At 127 cells per row that costs 254 extra updates. One halo row cannot suffice in general. Place a unit impulse on row 31 in an interior column, with zeros elsewhere. The same column on row 33 receives 1/64 after two steps through two successive weights of 1/8. Without row 31 the input looks identical to all zeros.

## From two steps to any depth

[The Lean induction](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/lean/Series32/Halos.lean) proves that agreement contracts inward by at most one row per step. The theorem `heat_halo` assumes correct initial rows, matching boundaries and synchronous updates on the shrinking interval. It permits stale values elsewhere. The measured solver exchanges every step. This two-step schedule is a design exercise.

# Why did four ranks take longer?
%%%
tag := "part-05"
%%%

The N = 128 runs used one Windows 11 host, an Intel Core i3-N305, GNU Fortran 16.2.0 and Intel MPI 2021.20.0 with shared memory and core pinning. Each configuration warmed up once and repeated nine times in one launch. Times are milliseconds.

```
Solver | Compute | Exchange | Median total | Q1 to Q3
Serial | 21.2133 | 0 | 21.2133 | 19.59–24.09
MPI 1 | 21.2351 | 0 | 21.2351 | 18.84–22.60
MPI 2 | 8.9770 | 7.4785 | 16.4555 | 14.73–17.96
MPI 4 | 23.6608 | 5.1185 | 28.7793 | 12.22–35.46
```

## Exercise 5 · Reconstruct the median

Take the longest local elapsed interval in each trial, then select the fifth of nine sorted totals. In the [four-rank records](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/results/rank_times.csv) trial one supplies this median. Rank zero spent 23.6608 ms computing and 5.1185 ms exchanging. Rank three spent 23.8122 ms exchanging, including waits. Adding these two ranks' largest components invents a duration no rank observed.

## Make a decision

Two ranks gave the best [median](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/results/timing.csv), a speedup of 1.29 over serial. Four ranks sometimes finished sooner, with much wider variation. Waiting can reflect a delayed peer. The cause remains unresolved. Startup, initialization, gathering and file writes fall outside the loop timer. [Repeat the experiment](https://github.com/AItoBit/programming-ai-cryptography-books/blob/122606e850cd1d958dbded1b53e36aab50257817/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32M-heat/README.md) across independent launches before choosing a deployment size.
