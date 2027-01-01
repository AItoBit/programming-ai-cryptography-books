# 13D — Translating Programs With Exact Contracts

PDF page 17 and languages.json specify OCaml, Rust and Lean 4. OCaml implements source evaluation and supervised Rust source generation. Rust implements an independent stack compiler and executes the generated source. Python is a supplemental correspondence harness. The range is inclusive plus or minus 1,000,000 at every arithmetic node. Generated Rust compiles independently and checks intermediate and runtime input bounds.

From the volume, run `RUSTUP_TOOLCHAIN=1.87.0 bash code/check.sh` with ocamlopt and Python 3.12. The actual toolchain versions are in evidence/runtime.log. From lean run `lake build` with Lean 4.19.0. Read the continuation theorem, guard characterization and proof audit in Translation.lean and evidence/lean.log. The fixture corpus is data/expressions.json; executable observations and generated source are under evidence. The materialization scripts and lockfiles build the HTML and PDF from Verso.

Primary references consulted 2 January 2027: [OCaml Int64 interface](https://github.com/ocaml/ocaml/blob/5.2.1/stdlib/int64.mli), [Rust 1.87 integer implementations](https://github.com/rust-lang/rust/blob/1.87.0/library/core/src/num/int_macros.rs), and [Xavier Leroy, Formal verification of a realistic compiler](https://xavierleroy.org/publi/compcert-CACM.pdf).
