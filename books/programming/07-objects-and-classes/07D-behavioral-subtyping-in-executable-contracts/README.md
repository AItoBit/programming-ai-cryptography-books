# 07D · Behavioral Subtyping in Executable Contracts

A bounded mutable stack, an audited refinement, and a deliberately broken
duplicate-dropping subtype. Eiffel executes inherited contracts. Lean
checks the discrete stack model, projected refinement and exact witnesses.

[PDF](pdf/07D.pdf) · [Verso project](verso/) · [Eiffel code](code/) ·
[Lean proof library](lean/Contracts.lean) · [Recorded results](evidence/)

Use Linux x86-64 and [Gobo Eiffel 26.12.31+5b803da](https://github.com/gobo-eiffel/gobo/releases/tag/gobo-26.12).
Point `GOBO` at the directory containing `bin/gec` and `library/free_elks`.
The input archive digest is in [toolchain.sha256](evidence/toolchain.sha256).
Run `GOBO=/path/to/gobo bash code/check.sh` and `(cd lean && lake build)`.
The library pins Lean 4.19.0. `code/contracts.ecf` explicitly enables runtime
preconditions, postconditions, class invariants and check assertions.
