# Why This Loop Is Slow

Volume 20U, catalog page 24. C measures row-first, column-first and blocked traversal. Python independently checks the results and plots time against working-set bytes. Lean proves the checksum relations in the list model.

Run `bash code/check.sh` from the volume directory with GCC, Python 3 and Matplotlib on Linux. It produces the checked [samples](evidence/samples.csv), [summary](evidence/summary.csv), [plot](evidence/traversal.png) and [sanitizer exercise output](evidence/ubsan.csv). Load [the Lean library](lean/Traversal.lean) with `cd lean && lake build`. The [manuscript](verso/Book.lean) specifies prerequisites, interval boundaries, patterns, clock and scope of the measurements.

The raw timings include nine trials per method and shape on one CPU run. The plot shows medians and observed ranges. Every timed result is checked independently. Code and compiler versions are recorded in [runtime evidence](evidence/runtime.log).
