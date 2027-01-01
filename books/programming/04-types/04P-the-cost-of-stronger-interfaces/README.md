# 04P · The Cost of Stronger Interfaces

Page 8 and languages.json specify TypeScript, Kotlin and Swift. Each language has a guarded common-client implementation and a phase-indexed implementation. The generator appends the matched positive path or an isolated invalid call to each source.

```bash
export TSC="tsc"
export KOTLINC="kotlinc"
export KOTLIN_RUN="kotlin -classpath"
export SWIFTC="swiftc"
python3 code/measure.py
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Reproducing the timing campaign rewrites data/builds.csv and data/negative.csv. The negative diagnostics depend on the compiler version. The captured experiment used TypeScript 5.8.3 with Node 24.24.0, Kotlin JVM 2.1.21 run with OpenJDK 21.0.13.1, and Swift 6.1.2 targeting x86-64 Linux. The Kotlin invocations used the compiler entry point with -no-stdlib -no-reflect and kotlin-stdlib 2.1.21 on the explicit compile and runtime classpaths. For Kotlin the runner receives the JAR path and MainKt. Python is supplemental measurement tooling. Lean 4.19.0, Verso v4.19.0-patch1, ReportLab 4.4.10 and pdftotext build and compare the editions.

Five pairs per language, thirty successful builds, nine compile-time refusals and nine runtime refusals were checked. Timing differences are within-language observations of this harness. The Lean proofs model transitions and erasure without assuming any ownership guarantees.

