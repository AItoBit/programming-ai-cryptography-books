# 02M · From Events to Streams

Page 6 and languages.json require Scala and Clojure. Both implement push and pull over the same finite event-time protocol. Lean is the additional mathematical model. Python generates the workloads, checks complete outputs and collects Linux process peak RSS. The evidence was generated with OpenJDK 21.0.13.1, Scala 2.13.16, Clojure 1.12.0, spec.alpha 0.5.238, core.specs.alpha 0.4.74, and CPython 3.12.16. The six Maven Central jars and their SHA-256 digests are listed in data/jars.sha256.

Use a directory containing the jars, with the exact filenames shown in that manifest:

```bash
JARS=/absolute/path/to/jars
(cd "$JARS" && sha256sum -c /absolute/path/to/volume/data/jars.sha256)
mkdir -p /tmp/window02m-classes
java -Dscala.usejavacp=true -cp "$JARS/*" scala.tools.nsc.Main -d /tmp/window02m-classes code/Window.scala
SCALA_CP="/tmp/window02m-classes:$JARS/scala-library-2.13.16.jar"
java -cp "$SCALA_CP" Window push data/edge.trace
java -cp "$SCALA_CP" Window pull data/edge.trace
java -cp "$JARS/*" clojure.main code/window.clj push data/edge.trace
java -cp "$JARS/*" clojure.main code/window.clj pull data/edge.trace
python -B code/check.py "$SCALA_CP" "$JARS/*" /tmp/window02m-run > /tmp/window02m.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

Replay CSV fields include accepted and late totals, peak live windows, allocated event slots and peak process RSS in KiB. RSS includes JVM startup and runtime memory and will vary by execution. Match the deterministic columns when comparing fresh results. The checker uses Linux wait4. Lean 4.19.0 and Verso v4.19.0-patch1 are pinned. The PDF build uses ReportLab 4.4.10 and the format check uses pdftotext.

A burst header is B followed by length. Each subsequent record is E followed by an event timestamp or W followed by a watermark. Timestamps and watermarks are nonnegative decimal values at most one billion. Bursts are capped at 1,048,576 records. A decrease in watermark or a truncated burst fails replay. Use normal process exit and complete output when consuming the protocol. Evidence for valid inputs is in data/replay.csv. The abstract model retains historical counts for its proof and has no JVM allocation semantics.
