# 13P — The Polyglot Reproduction Lab

The PDF catalog page 17 and languages.json specify Gleam, Elixir, Erlang and Scala. Erlang, Elixir and Gleam use the same installed OTP BEAM. Scala uses Scala 2.13.16 and the installed JDK. Gleam 1.11.1 compiles to Erlang with stdlib 0.44.x (the committed manifest gives the exact package). Python is an additional protocol driver. Lean 4.19.0 formalizes the reference queue, not the native runtime.

Run `SCALA_HOME=/path/to/scala-2.13.16 bash code/check.sh` with the four toolchains and Python 3.12 on PATH. The script compiles all native sources, captures exact runtime versions, exercises the common protocol, kills each process after the checkpoint boundary and restores from the stored bytes. The raw rates and paired run order are in evidence/samples.csv. One processor affinity and one BEAM normal scheduler are used. The timed values are synchronous local request/reply rates after warm-up, with separately measured readiness, and the JVM is reported separately. No physical machine failure or replicated recovery is asserted.

Run `(cd lean && lake build)` for the queue invariants and exercise declarations. The pinned Verso project and checked format scripts reproduce the HTML and PDF.

Primary references consulted 2 January 2027: [Erlang OTP queue](https://www.erlang.org/doc/apps/stdlib/queue.html), [Elixir IO](https://hexdocs.pm/elixir/1.17.3/IO.html), [Gleam 1.11.1 source](https://github.com/gleam-lang/gleam/tree/v1.11.1), [Gleam external functions](https://tour.gleam.run/advanced-features/externals/), and [Scala 2.13.16](https://www.scala-lang.org/download/2.13.16.html).
