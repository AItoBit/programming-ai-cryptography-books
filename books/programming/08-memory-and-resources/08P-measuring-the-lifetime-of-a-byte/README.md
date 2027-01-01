# Measuring the Lifetime of a Byte

Volume 08P compares Java G1, Go's tracing collector, and Rust's ordinary destruction for the same bounded cache. The distinction between logical payload, process RSS, timed cache updates and reported collector events is the central subject.

- [PDF](pdf/08P.pdf), [HTML](verso/08P.html), and [Verso](verso/Book.lean).
- [Java](code/Lifetime.java), [Go](code/lifetime.go), [Rust](code/lifetime.rs), and their [common driver](code/measure.py).
- [Lean model and proofs](lean/Lifetime.lean) with [axiom audit](evidence/lean.log).
- [Measured results](data/RESULTS.md), [per-process summary](data/summary.csv), [all timed operations](data/operations.csv), [collector event samples](data/gc-events.csv), and [versions and run log](evidence/runtime.log).

## Reproduce on Linux

Use Eclipse Temurin 21.0.7+6, Go 1.24.4, Rust 1.87.0 and Python 3.12 with a procfs that exposes a child process's smaps_rollup. The driver selects the first logical CPU in the current affinity mask. It executes Java with G1 and a 32–128 MiB heap, sets Go to one logical processor with GOGC=100 and no soft memory limit, and compiles Rust in optimized mode. The driver validates counts and checksums before reporting measurements.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```

The Verso project pins v4.19.0-patch1 and Lean 4.19.0. Its generated book JSON is the input to pdf/build.py. The edition evidence records the PDF and portable HTML parity check.
