# 12U — Write a Bytecode Interpreter

The catalog and languages.json specify Rust and Python for this volume (source catalog, page 16). Lean 4 is the proof language and Verso builds both reading editions.

- `RUSTUP_TOOLCHAIN=1.87.0 bash code/check.sh` builds the Rust 2024 interpreter. Python 3.12 compiles the source, runs the independent AST and bytecode evaluators, and checks both results and instruction traces. Standard libraries only. `data/programs.json` records the original fixtures.
- `(cd lean && lake build)` uses Lean 4.19.0. All audited declarations are in `lean/Bytecode.lean`. The continuation theorem treats structured control and explicitly expanded call bodies. Native equivalence on the fixtures is tested separately.
- See the pinned Verso project and `evidence/editions.log` for build and parity evidence. `evidence/runtime.log` records observed results and patch-level versions. The exercise solutions use the full check script and both language implementations.

Primary references checked 1 January 2027: [WebAssembly Core 3.0 execution (11 December 2026)](https://webassembly.github.io/spec/core/exec/index.html), [Rust 1.87.0 wrapping arithmetic implementation](https://github.com/rust-lang/rust/blob/1.87.0/library/core/src/num/uint_macros.rs), and [Python 3.12 integer bitwise operations](https://docs.python.org/3.12/library/stdtypes.html#bitwise-operations-on-integer-types). WebAssembly is background. This teaching bytecode is an independent format.
