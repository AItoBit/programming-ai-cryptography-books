# Can a Generator Explain Its Own Output?

[PDF](pdf/11F.pdf) · [HTML](verso/11F.html) · [Verso](verso/) · [Lean](lean/Spans.lean)

[Rust expander](code/spans.rs), [TypeScript expander](code/spans.ts), [independent fixture checker](code/verify.py), [raw generated segments](data/maps.txt) and [precision by depth and edit](data/precision.csv). The assigned languages both implement the same small custom macro language. The probes are diagnostics produced by that language, not compiler-native Rust or TypeScript diagnostics.

Use Rust 1.87.0, Node 22.17.0, TypeScript 5.9.3, Python 3.12 and Lean 4.19.0. The runner evidence records the exact releases and proof dependencies.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```
