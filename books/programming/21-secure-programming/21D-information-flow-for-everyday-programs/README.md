# Information Flow for Everyday Programs

Catalog 21D, page 25. OCaml implements a terminating language and its information-flow checker. Lean 4 proves public expression agreement, the private-context frame theorem and final-store noninterference.

Run `bash code/check.sh` on Linux with OCaml. It compiles [the checker and executable exercises](code/flow.ml) and runs the finite comparison described in the [manuscript](verso/Book.lean). See [worked inputs](data/exercises.csv) and [execution evidence](evidence/runtime.log). Run `cd lean && lake build` for [the formal model](lean/Flow.lean). The proof observes only the final public value and is independent of implementation timing.
