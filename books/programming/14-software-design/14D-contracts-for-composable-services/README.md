# 14D — Contracts for Composable Services

Page 18 of the catalog and languages.json specify TLA+ and Go. The labelled transition system models one order, an atomic per-stage effect marker, and bounded retries. The Go executable enumerates finite histories. TLC checks reachable states, safety and liveness and records the two missing-premise counterexamples. Python orchestrates the comparison. Lean 4.19.0 proves an independent model of a reusable marker and bounded acknowledgements.

Run `TLA_JAR=/absolute/path/tla2tools.jar bash code/check.sh` with TLA+ tools 1.7.4, Java, Go 1.22 and Python 3.12. The jar is from the upstream release and its actual checksum is recorded by CI. The TLA+ source is code/Workflow.tla. Configurations, actual checker outputs and exact Go histories appear under evidence. The proof library uses `(cd lean && lake build)`. The fixed Verso manifest and scripts regenerate PDF and HTML. See data/cases.json for the expected checker outcomes.

Primary references consulted 2 January 2027: [Lamport's TLA+ tools](https://lamport.org/tla/tools.html), [TLA+ tools source at v1.7.4](https://github.com/tlaplus/tlaplus/tree/v1.7.4), [TLA+ examples](https://github.com/tlaplus/Examples) and the [Go language specification](https://go.dev/ref/spec).
