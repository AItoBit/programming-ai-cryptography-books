# 06P · The Runtime Cost of Abstraction

The catalog calls for Rust, C++ and Swift. This edition implements a direct
loop, a lazy pipeline, a runtime callback, and materialization with fresh and
reused storage. All implementations consume the same arithmetic workload.
Lean 4 checks the reference model and the scope of the integer claims.

Read [the PDF](pdf/06P.pdf) or [the Verso edition](verso/06P.html). The
[proof library](lean/Reduction.lean) uses Lean 4.19.0. Raw execution data,
toolchain metadata and generated-code excerpts are under [data/](data/).
The complete benchmark runner, sources, and analysis are under [code/](code/).

Run from the volume root on x86-64 Linux with Python 3, GNU objdump, and a
C++20, Rust 2021 or Swift toolchain.

```sh
python3 code/run.py cpp g++ observed 14
python3 code/run.py rust 'rustup run 1.87.0 rustc' observed 1.87.0
python3 code/run.py swift swiftc observed 6.1.2
python3 code/summarize.py observed
(cd lean && lake build)
```

The label argument is a filename label. The runner records the actual
compiler version and command independently. Use the compiler versions in
the evidence files to reproduce the experiment. Copy the workflow only
when intentionally scheduling an independent reproduction.
