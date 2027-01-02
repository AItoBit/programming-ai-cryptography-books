# Can Optimizers Emit Checkable Evidence?

Volume 19F, catalog page 23. Required languages and systems are MLIR, Lean 4 and C++. Python generates cases and analyzes the evidence.

- MLIR 18 runs the actual `--canonicalize` pass on each single-function module.
- C++17 independently parses both snapshots and checks two rule identifiers.
- Lean 4 proves the operator-and-literal guard sound for natural numbers interpreted modulo 256, and checks examples and unsupported guards.

Run `bash code/check.sh` with `mlir-opt-18`, `g++` and Python 3. Look in [evidence/replay](evidence/replay) for the input, normalized source and canonicalized output of every case, accepted certificate records, coverage rows and checker timings. Rebuild the proof library with `cd lean && lake build`.

[C++ source](code/check.cpp) · [Python lab](code/replay.py) · [Lean source](lean/Certificates.lean) · [corpus](data/corpus.csv). The proof is for the model's inference rules, and the executable correspondence for the parser is tested against concrete snapshots. The reported coverage is per changed return expression in the fixed corpus.
