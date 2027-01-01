# The Many Ways a Job Can End

[PDF](pdf/09U.pdf) · [HTML](verso/09U.html) · [Pinned Verso project](verso/) · [Lean model](lean/Import.lean)

Use the two native importers to replace a file only after validating a complete sequence of decimal records. The lab observes cancellation at six boundaries, checks partial output and descriptors while the tested process is still alive, and compares both command-line outputs with the same fixture.

- [Go implementation](code/importer.go) and [tests](code/importer_test.go)
- [Kotlin implementation](code/Importer.kt) and [tests](code/ImporterTest.kt)
- [Runtime evidence](evidence/runtime.log), [Lean axiom audit](evidence/lean.log) and [format audit](evidence/editions.log)

The experiment uses Linux, Go 1.24.4, Kotlin 2.2.21 and Eclipse Temurin 21.0.7+6. The test of open descriptors needs Linux procfs. Go accepts an interrupt through its context. Kotlin exposes a cancellation flag to an embedding process and a deterministic cancellation option in the command line. Crash consistency, JVM forced termination, replacement races with other writers and power loss are outside the fixture.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```
