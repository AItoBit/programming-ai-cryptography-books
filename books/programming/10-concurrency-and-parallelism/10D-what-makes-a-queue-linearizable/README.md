# What Makes a Queue Linearizable?

[PDF](pdf/10D.pdf) · [HTML](verso/10D.html) · [Verso](verso/) · [Lean](lean/History.lean)

A bounded checker for complete histories of an initially empty FIFO. [Rust program](code/history.rs), [independent permutation oracle](code/oracle.py), [input corpus](data/histories.txt) and [decisions with witnesses](data/decisions.csv). The oracle is additional Python tooling.

Build with Rust 1.87.0, Python 3.12 and Lean 4.19.0. See [execution evidence](evidence/runtime.log), [axiom dependency audit](evidence/lean.log) and [format parity](evidence/editions.log).

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```

Rust reports original positions. The Lean certificate uses the equivalent sequence of indices into a shrinking list. Its soundness theorem covers that abstract validator; the independent oracle checks native search and witnesses on the corpus. Neither establishes correctness for pending or unbounded executions.
