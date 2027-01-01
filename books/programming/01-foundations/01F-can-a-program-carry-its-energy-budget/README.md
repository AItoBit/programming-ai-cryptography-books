# 01F · Can a Program Carry Its Energy Budget?

**Draft.** Abstract cost certificates and two CPU timing campaigns are complete. Physical-board energy measurements are pending.

Page 5 of the catalog PDF and languages.json require Rust and Lean 4. code/certificate.rs implements the certificate parser, Rust interpreter, CPU timing and optional meter acquisition. lean/Budget.lean proves the abstract checker theorem and supporting fixture and sensor arithmetic. The analysis script is extra, using the Python standard library.

| Component | Recorded version |
| --- | --- |
| Rust and LLVM | Rust 1.87.0 (17067e9ac), LLVM 20.1.1 |
| Python | CPython 3.12.16 |
| Lean / Verso | 4.19.0 / v4.19.0-patch1 (locked manifest) |
| Host | Linux x86-64, AMD EPYC 9V45 |
| PDF generator | ReportLab 4.4.10 |

```bash
rustc --edition=2024 -C opt-level=3 -D warnings code/certificate.rs -o /tmp/01F-cert
rustc --edition=2024 --test -D warnings code/certificate.rs -o /tmp/01F-unit
/tmp/01F-unit
/tmp/01F-cert run data/nested.cert
/tmp/01F-cert run data/invalid.cert # expected exit 1, no CSV
/tmp/01F-cert pair 31 data/contiguous.cert data/strided.cert > /tmp/01F-host.csv
python -B code/summarize.py /tmp/01F-host.csv
python -B code/summarize.py data/cpu-pairs.csv
python -B code/summarize.py data/cpu-repeat.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The CPU CSVs show wall-clock elapsed duration, not cycles or energy. Timing varies across executions. The Lean proof library checks the abstract checker, not the optimized native execution or the hardware. The formats check requires pdftotext.

On an authorized board with a readable powercap domain, set METER_PATH to the real directory and JUSTIFIED_MAX_WATTS to a measured or documented upper envelope for that domain and device configuration. Use a new path per campaign and preserve raw samples.

```bash
/tmp/01F-cert pair 31 data/contiguous.cert data/strided.cert "$METER_PATH" "$JUSTIFIED_MAX_WATTS" > /tmp/01F-board.csv
python -B code/summarize.py --energy /tmp/01F-board.csv
```

Before reporting energies, document board, sensor domain, range, sample resolution, measurement overhead, operating conditions and the power envelope. An external meter requires a separately calibrated adapter. The software rejects observations with ambiguous rollover or an implausible energy delta. The meter arithmetic tested here used synthetic data and did not exercise a physical sensor.
