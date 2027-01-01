# Measured CPU results

Each range is the minimum and maximum across three fresh processes.
The service percentiles summarize timed cache puts. Collector events are
runtime-specific and their sample counts are shown separately.

| Profile | Runtime | Live bytes | RSS (KiB) | Per-process service p99 (ns) | Collector events |
| --- | --- | ---: | ---: | ---: | ---: |
| wide | java | 4194304 | 96272–100948 | 22326–26936 | 2 |
| wide | go | 4194304 | 12180–12216 | 45465–48253 | 21 |
| wide | rust | 4194304 | 6260–6340 | 1300–1468 | n/a |
| narrow | java | 4194304 | 74600–74928 | 9955–11213 | 3 |
| narrow | go | 4194304 | 12156–12396 | 27160–32727 | 9 |
| narrow | rust | 4194304 | 6256–6344 | 711–727 | n/a |

See operations.csv for the 18,432 raw intervals, gc-events.csv for the
separately sampled collector events, summary.csv for each process and
../evidence/runtime.log for the measured platform and compiler versions.
