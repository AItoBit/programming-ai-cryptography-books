# 18D · Correct Incremental Compilation

Catalog page 22 and languages.json specify Lean 4 and OCaml. Run `bash code/check.sh` with OCaml 4.14.1 and `lake build` from `lean` with Lean 4.19.0. The script records the actual OCaml version and compiles a standalone test. The graph's nodes are ordered by zero-based index. Each input line holds a nonnegative source integer and any earlier dependency IDs. The OCaml implementation uses exact keys and rejects overflow, invalid graph edges and mismatched cache lengths. It constructs caches in-process from successful builds.

`data/graph.txt` fixes the input graph. `evidence/builds.csv` records initial, warm, edited and stale outcomes. [Incremental.lean](lean/Incremental.lean) proves `reuse_agrees` for a trusted cache and the same starting prefix. The default for out-of-range lookup makes the model total. The native program disallows those edges. The proof concerns exact natural-number arithmetic and the mathematical evaluator. The actual tests check OCaml correspondence on the declared fixtures.

Run `lake build manual` and `.lake/build/bin/manual` under `verso` with its pinned manifest. From the volume root run `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json`.

Primary references: Mokhov, Mitchell and Peyton Jones, [Build Systems à la Carte](https://www.microsoft.com/en-us/research/wp-content/uploads/2018/03/build-systems-5ab0f42d0f937.pdf), ICFP 2018, and the [OCaml Array API](https://ocaml.org/manual/4.14/api/Array.html).
