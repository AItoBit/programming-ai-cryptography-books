# Scaling Beyond One Socket

**Draft. The runner experiment is complete. Cross-socket hardware measurements and page placement validation are pending.**

[PDF](pdf/10P.pdf) · [HTML](verso/10P.html) · [Verso](verso/) · [Lean](lean/Steal.lean)

[C++/OpenMP benchmark](code/steal.cpp), [R analysis](code/analyze.R), [topology](evidence/topology.log), [raw observations](data/), [scaling curves](data/scaling.svg), [runtime results](evidence/runtime.log) and [Lean axiom audit](evidence/lean.log).

Build on Linux with GNU C++ 13, OpenMP, base R, numactl and Lean 4.19.0. The benchmark uses actual worker placements from the runtime on the available host. See the logs for exact versions and the effective CPU set.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```

Closing the draft requires an authorized Linux host with at least two physical CPU sockets and usable NUMA nodes, permission to pin comparable core teams, and an independent check of page residence. Record CPU and node identities, allowed sets, effective bindings, first-touch residency and raw measurements while changing locality independently of load skew. Keep these CPU-runner results as a separate local reference.
