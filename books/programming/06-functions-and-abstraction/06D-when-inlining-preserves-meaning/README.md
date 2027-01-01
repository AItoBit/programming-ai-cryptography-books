# 06D · When Inlining Preserves Meaning

The catalog calls for Lean 4 and Haskell. This edition develops capture-avoiding
substitution for a pure integer expression language. It proves a restricted
inlining rule and tests where that rule fails in an interpreter with state.

| Deliverable | Path |
|---|---|
| PDF | [pdf/06D.pdf](pdf/06D.pdf) |
| Verso project and rendered book | [verso/](verso/) |
| Haskell implementation and solutions | [code/](code/) |
| Lean library | [lean/Inlining.lean](lean/Inlining.lean) |
| Fixtures and evidence | [data/](data/), [evidence/](evidence/) |

Run `bash code/check.sh` with GHC 9.6.6 and `(cd lean && lake build)`
with Lean 4.19.0. The Verso project pins its dependency and generation
commands in [verso/README.md](verso/README.md).

Lean proves equality of evaluation for every total environment in the pure
model. The Haskell tests give executable correspondence on a bounded family.
Runtime and effect claims apply only to the stated evaluators.
