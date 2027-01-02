# Building an Abstract Interpreter

Volume 19M implements interval analysis for a small loop language, compares it with concrete bounded executions and reports false alarms. The collection source sheet is page 23. The required implementations are OCaml and Python. Lean 4 supplies the accompanying proofs.

| Language | Source | Reproduce |
| --- | --- | --- |
| OCaml | [interval.ml](code/ocaml/interval.ml) | `bash code/check.sh` compiles the program with `ocamlc` and runs the suite |
| Python | [interval.py](code/python/interval.py) | `python3 code/python/interval.py < data/cases.tsv` runs the same program rows |
| Lean 4 | [Interval.lean](lean/Interval.lean) | `cd lean && lake build` builds the proof library and prints axiom dependencies |

The test script also prints the installed OCaml and Python versions. See [runtime evidence](evidence/runtime.log) for versions, both implementations' results and malformed-input checks. See [Lean evidence](evidence/lean.log) for the kernel-checked declarations and [edition evidence](evidence/editions.log) for format parity and build metadata.

Rows in [cases.tsv](data/cases.tsv) contain ID, seed, loop count, left delta, right delta and forbidden target. Literals are decimal with absolute value up to one million. Counts are in zero through twelve and deltas are ordered. Each row denotes one program whose choices are independent at each step. The output names the ID and endpoints, then records the interval alarm, parity alarm, concrete violation and distinct concrete values. Compare with [expected.tsv](data/expected.tsv).

The grid contains 24,500 deterministic parameter combinations. Reported false alarms are disagreements with complete concrete execution on that grid. The theorem `sound` applies to every finite loop count over mathematical integers under the displayed ordering hypothesis. The OCaml and Python executables are compared against the independent oracle in the checker.
