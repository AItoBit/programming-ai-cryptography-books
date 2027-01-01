# 08M · Building a Tracing Garbage Collector

[PDF](pdf/08M.pdf) · [Verso](verso/) · [Code](code/) · [Lean 4](lean/Tracing.lean)
· [Pause chart](data/pauses.svg) · [Summary CSV](data/summary.csv)

Run `bash code/check.sh` on Linux with C11, Zig 0.15.2, Python 3,
and taskset. It compiles both implementations and regenerates the results.
Run `(cd lean && lake build)` with the pinned Lean 4.19.0 toolchain.
Compiler versions and CPU model are in evidence/runtime.log.
