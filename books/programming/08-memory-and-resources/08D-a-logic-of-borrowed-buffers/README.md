# 08D · A Logic of Borrowed Buffers

[PDF](pdf/08D.pdf) · [Verso](verso/) · [Rust laboratory](code/)
· [Lean 4 proof library](lean/Permissions.lean) · [Trace](data/trace.csv)

From this directory run `bash code/check.sh` using Rust 1.87.0 and
`(cd lean && lake build)` with Lean 4.19.0. The edition is a
single-threaded logical-permission model with an executable buffer
interpreter, rather than a model of the entire Rust type system.
