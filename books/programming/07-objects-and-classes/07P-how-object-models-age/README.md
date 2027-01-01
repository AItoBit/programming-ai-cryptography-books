# 07P · How Object Models Age

The same old client runs against four snapshots of a quotation API in
Ruby, Java and PHP. An executable matrix distinguishes arithmetic behavior,
Java source and JVM linkage, and the dynamic call boundaries in Ruby and PHP.

[PDF](pdf/07P.pdf) · [Verso project](verso/) · [Versioned source](code/) ·
[Lean 4 proofs](lean/Evolution.lean) · [Recorded matrix](data/observed/matrix.csv)

Run `bash code/check.sh /tmp/07p-results` from this directory.
The default executables are `java`, `javac`, `ruby --disable-gems`, and
`php -n`. Override them with `JAVA`, `JAVAC`, `RUBY`, or `PHP`.
The Java sources target Java 21. The measured runner used Ruby 3.3.14,
OpenJDK 21.0.13.1 and PHP 8.4.29. Its compiler was javac 25.0.5.1.
See the full versions in [data/observed/versions.json](data/observed/versions.json)
and the package digests in [evidence/toolchain.sha256](evidence/toolchain.sha256).
Use `(cd lean && lake build)` to reproduce the formal audit.
