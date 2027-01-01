# 04U · Make Invalid States Hard to Write

Page 8 and languages.json require Rust and F#. Both projects implement a single-copy loan workflow and check integer-day policies. The Lean model proves the tag-level transition exclusions and date conditions for successful abstract transitions. No external packages are needed.

```bash
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Rust 1.85.1 uses edition 2021, with warnings treated as errors. F# 8 runs using F# Interactive 12.8.403.0 on .NET SDK 8.0.419. The two accepted programs agree on the fourteen fixed date cases and check the failure recovery path. Both compilers reject each of the two impossible renewals. The dates are ordinal days in an externally chosen civil calendar. Loan values are not shared storage transactions.

Lean 4.19.0 and Verso v4.19.0-patch1 are pinned. PDF reproduction uses ReportLab 4.4.10 and pdftotext. The executed results, axiom audit and equation-to-edition checks are in evidence/.

