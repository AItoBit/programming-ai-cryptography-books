# Threads, Queues and a Working Pipeline

[PDF](pdf/10U.pdf) · [HTML](verso/10U.html) · [Verso project](verso/) · [Lean model](lean/Pipeline.lean)

[Go](code/metadata.go) and [Python](code/metadata.py) read image headers through bounded worker queues. The [fixture and oracle](code/verify.py) generate known metadata, duplicate paths, bad headers and missing files. [Raw output](data/), [runtime logs](evidence/runtime.log) and [axiom audit](evidence/lean.log) record the results.

Use Go 1.24.4, Python 3.12, Pillow 13.0.0 and Lean 4.19.0. The comparison uses trusted synthetic PNG and JPEG files on Linux. Header reads do not validate scan data or guarantee that an image renders.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```
