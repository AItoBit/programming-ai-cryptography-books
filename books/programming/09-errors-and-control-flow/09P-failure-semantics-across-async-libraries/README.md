# Failure Semantics Across Async Libraries

[PDF](pdf/09P.pdf) · [HTML](verso/09P.html) · [Verso source](verso/) · [Lean model](lean/AsyncFailure.lean)

The comparison uses Python asyncio, Node.js JavaScript and Kotlin/JVM coroutines. One shared [phase schedule](data/schedules.txt) drives native gates in each runtime. Immutable expected observations and independently produced observed rows are paired by name. See [runtime](evidence/runtime.log), [proof audit](evidence/lean.log) and [parity](evidence/editions.log).

Use Python 3.12, Node 22.17.0, Temurin 21.0.7+6, Kotlin 2.2.21, kotlinx-coroutines 1.10.2 and Lean 4.19.0. Exact installed versions are in the runtime log.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

These are wall-clock-free schedule interventions. The recorded fields describe behavior of the selected adapters and ownership graph, rather than throughput or all behaviors of the three runtimes.
