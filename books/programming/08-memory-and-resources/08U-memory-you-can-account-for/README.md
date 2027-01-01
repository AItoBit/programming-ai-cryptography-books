# 08U · Memory You Can Account For

A 32-byte editor arena in C11 and safe Rust, with an allocation map,
rejection tests and independent byte-for-byte fixture verification.

[PDF](pdf/08U.pdf) · [Verso](verso/) · [Code](code/) · [Lean 4](lean/Arena.lean)
· [Expected trace](data/expected.txt) · [Build evidence](evidence/)

From this directory run `bash code/check.sh`, then `(cd lean && lake build)`.
Use C11 and Rust 2021. The runner pins Rust 1.87.0 and records the actual
C compiler in evidence/runtime.log. The book and model pin Lean 4.19.0.
