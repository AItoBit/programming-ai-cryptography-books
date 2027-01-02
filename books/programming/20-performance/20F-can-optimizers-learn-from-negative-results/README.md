# Can Optimizers Learn From Negative Results?

Volume 20F, page 24. Python orchestrates TVM 0.27.0.post1 compilation and independent NumPy validation. The study preserves every unsuccessful candidate instead of treating a censored observation as a timing. Lean proves properties of a complete ranked candidate space.

Run `bash code/check.sh`, then inspect [candidate outcomes](evidence/outcomes.csv), [timing groups](evidence/samples.csv), [held-out replays](evidence/replay.csv), [generated TIR](evidence/tir/) and [versions](evidence/dependencies.txt). The input [manifest](data/workloads.csv) fixes the operator split. Use `cd lean && lake build` to rebuild and audit the [Lean library](lean/Replay.lean).

The simple ordering policies run on a finite space of real LLVM CPU compilations. The synthetic blacklist counterexample is separate from the timings. Reported numbers describe this CPU, corpus and budget.
