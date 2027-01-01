# Macros That Respect Names

[PDF](pdf/11M.pdf) · [HTML](verso/11M.html) · [Verso source](verso/) · [Lean model](lean/Hygiene.lean)

The [Racket](code/pipeline.rkt) and [Common Lisp](code/pipeline.lisp) programs expand and run pipelines. [Native outputs](data/) and [macro expansion logs](evidence/) record caller collisions and the intentional capture control. Linux packages provide Racket and SBCL. The exact installed releases are in the runtime log. The verifier also uses Python 3.12 and Lean 4.19.0.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```

The formal model concerns lookup and updates under defined name freshness. It does not model the full syntax transformer of either production compiler.
