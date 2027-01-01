# Transactions Without a Database

[PDF](pdf/09M.pdf) · [HTML](verso/09M.html) · [Verso project](verso/) · [Lean model](lean/Replay.lean)

A journaled batch rename tool for a private Linux directory. The batch consists of pairwise-disjoint source and destination names. Recovery rolls forward an interrupted prefix, preserving the source bytes under the intended new names.

- [Rust command](code/rename.rs) and [C# command](code/Program.cs)
- [Shared process tests](code/test_replay.py) and [plan fixture](data/plan.csv)
- [Runtime results](evidence/runtime.log), [axiom audit](evidence/lean.log) and [format audit](evidence/editions.log)

Use Rust 1.87.0, .NET SDK 10.0.405, Python 3.12 and Lean 4.19.0. The Linux fixture uses ordinary files in a private directory, one operator, and an atomic same-directory rename. Each fault is a controlled process exit, with recovery in a different process. Arbitrary concurrent modification, device failure and crash durability are outside the tested protocol.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

The two commands accept `start ROOT PLAN [STOP]` and `resume ROOT`. STOP is a controlled fault number from zero to the number of pairs. The interruption exits with 75 and leaves the published journal. A successful resume removes that journal. An orphan staging journal is reported for inspection. Never reuse a directory containing valuable files for the lab.
