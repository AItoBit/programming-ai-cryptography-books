# 14P — Measuring the Price of a Service Boundary

Page 18 and languages.json specify Java, Go and SQL. Java provides the common entrance and modular pricing, Go provides the split pricing worker, and SQL defines the shared catalog. Python supplies the experimental driver. Java uses SQLite JDBC 3.50.1.0 and SLF4J 1.7.36. The experiment runs real loopback processes on one host with the toolchain versions in evidence/runtime.log.

From this volume run `bash code/check.sh` with JDK 17, Go 1.22 and Python 3.12. Set JDBC_CLASSPATH to the pinned jars. The CI workflow records archive hashes. The fixed workload is data/mix.json, with raw observations and exact summaries under evidence. Both policies are rebuilt for the source change experiment. The latency blocks exclude the deliberately stopped worker. Lean 4.19.0 compiles the standalone model with `(cd lean && lake build)`; the adjacent Verso project and scripts build PDF and HTML.

Primary references consulted 2 January 2027: [Java 17 HttpServer](https://docs.oracle.com/en/java/javase/17/docs/api/jdk.httpserver/com/sun/net/httpserver/HttpServer.html), [Go net/http](https://pkg.go.dev/net/http), [SQLite SELECT](https://www.sqlite.org/lang_select.html) and [Xerial SQLite JDBC 3.50.1.0](https://github.com/xerial/sqlite-jdbc/tree/3.50.1.0).
