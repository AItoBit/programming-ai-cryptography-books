# Can Recovery Plans Be Compiled?

[PDF](pdf/09F.pdf) · [HTML](verso/09F.html) · [Verso](verso/) · [Lean](lean/Plans.lean)

[Scala compiler](code/Planner.scala), [TLA+ model](code/Recovery.tla), and [declarations](data/workflows.txt). [Scala observations](data/observed.csv), [generated TLC run](evidence/tlc-generated.log), and [manual TLC counterexample](evidence/tlc-manual.log) are reproducible.

Use Temurin 21.0.7+6, Scala CLI 1.9.1 with Scala 3.3.6, TLA+ tools v1.8.0, Python 3.12 and Lean 4.19.0. Dependencies are fixed by version. The comparison covers bounded, serial, atomic abstract workflow steps and successful compensation. It does not measure a deployed workflow or guarantee reversal of a physical effect.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```
