# Parallel Algorithms for Irregular Graphs

[PDF](pdf/10M.pdf) · [HTML](verso/10M.html) · [Verso](verso/) · [Lean](lean/BFS.lean)

The [C++20/OpenMP program](code/bfs.cpp) compares vertex-partitioned and edge-partitioned frontiers with a serial queue BFS. [Raw per-level data](data/levels.csv), [generated summary](data/summary.csv), [analysis](code/analyze.py), [hardware and runtime](evidence/runtime.log) and [axiom audit](evidence/lean.log) belong to the same revision.

Use GNU C++ 13 with libgomp, Python 3.12, and Lean 4.19.0. The run uses teams of one and four, five paired measurements per graph and team with alternating order. The CPU affinity and active tool versions are in the runtime log. Compare work counts separately from wall-clock time.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```

The measurement graphs are a star with 32,768 leaves and a 48 by 48 grid. Other exact and randomized fixtures exercise isolated vertices, duplicate adjacency entries and self-loops.
