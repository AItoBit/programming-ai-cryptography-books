# 05M · Data Structures for Many Versions

Page 9 and languages.json require Clojure and Scala. Both implement an immutable 64-slot radix-four vector. The audit compares values of all archived roots, tested operations, and path occupancy with a Python tuple oracle.

```sh
python3 code/check.py --generate
mkdir -p /tmp/05m-classes
scalac -deprecation -feature -Xfatal-warnings -d /tmp/05m-classes code/Vectors.scala
python3 code/check.py 'clojure -M code/vector.clj' 'scala -classpath /tmp/05m-classes Vectors'
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Observed results use Clojure 1.12.0 via clojure.main, Scala 2.13.16 via scala.tools.nsc.Main and OpenJDK 21.0.13.1. The commands passed to check.py each receive an appended operations-file argument. The fallback direct JVM invocation takes a classpath containing the pinned jars and the Scala build directory. Python 3.12.16 is used only for the oracle and fixture generation. Lean 4.19.0 proves the binary model's update, trace and copy-count facts. Verso v4.19.0-patch1, ReportLab 4.4.10 and pdftotext produce and compare the editions.

