# 06F · Can a Compiler Choose a Module Boundary?

The catalog specifies LLVM and Python. This volume builds two-module LLVM
programs from an explicit call graph and tests a partition inferred from a
replayable Git history and real CPU call traces. The repository replay is
synthetic. Compilation, linking, traces and timing are executed.

| Artifact | Path |
|---|---|
| PDF | [pdf/06F.pdf](pdf/06F.pdf) |
| Verso project | [verso/](verso/) |
| Partition solver and test runner | [code/](code/) |
| Generated LLVM IR and evidence | [data/](data/) |
| Lean 4 model | [lean/Boundary.lean](lean/Boundary.lean) |

Use x86-64 Linux, Clang/LLVM 17, Python 3.12, Git and Lean 4.19.0.
The exact LLVM build, hardware and options are recorded in
[data/summary.json](data/summary.json).

```sh
python3 code/check.py --clang clang
python3 code/run.py --clang clang --output /tmp/06f-observed
python3 code/analyze.py /tmp/06f-observed
(cd lean && lake build)
```

The runner uses a temporary Git repository of its own. It leaves the
surrounding repository and any pre-existing build system untouched. The
short exercise check directly compiles the checked-in .ll sources.
