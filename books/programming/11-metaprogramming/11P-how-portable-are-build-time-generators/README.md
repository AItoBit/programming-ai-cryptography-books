# How Portable Are Build-Time Generators?

[PDF](pdf/11P.pdf) · [HTML](verso/11P.html) · [Verso](verso/) · [Lean](lean/Serialization.lean)

[Nim macro](code/serializer.nim.in), [Crystal macro](code/serializer.cr.in), [D CTFE mixin](code/serializer.d.in), and [common layouts](data/layouts.csv). The [driver](code/measure.py) materializes full sources, executes every valid build, checks wire output against a common oracle and archives diagnostics.

[Build samples](data/builds.csv) · [summary](data/summary.csv) · [compiler versions and diagnostics](evidence/)

Use Linux commands nim, crystal, ldc2, Python 3.12 and Lean 4.19.0. Compiler versions used in the measured campaign are recorded in runtime.log. An edit build changes the caller marker in the same workspace and keeps available tool caches. No assertion is made that all three compilers reuse the same phases.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```
