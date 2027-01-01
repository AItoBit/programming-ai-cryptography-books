# 01U · From Bits to a Running Machine

Page 5 of Programming_AI_Cryptography_2026(1).pdf and languages.json require Python and Assembly. The assembly listings use the sixteen-bit teaching ISA in this volume. Lean 4.19.0 is the companion proof language. All four listings use the included Python assembler. Python has no third-party runtime dependencies.

| Component | Version or path |
| --- | --- |
| Python | CPython 3.12.16, code/machine.py and code/test_machine.py |
| Assembly | 01U ISA described in the book, code/*.asm |
| Lean | 4.19.0, lean/Machine.lean |
| Verso | v4.19.0-patch1, pinned in verso/lake-manifest.json |
| PDF generator | ReportLab 4.4.10 |

From the volume root:

```bash
python -B -m unittest discover -s code -v
python code/machine.py assemble code/sum5.asm /tmp/01U-sum5.bin
cmp /tmp/01U-sum5.bin data/sum5.bin
python code/machine.py run /tmp/01U-sum5.bin --data data/inputs.txt > /tmp/01U-observed.csv
cmp /tmp/01U-observed.csv data/expected_hand.csv
python code/machine.py assemble code/store_sum.asm /tmp/01U-store.bin
python code/machine.py run /tmp/01U-store.bin --data data/inputs.txt
python code/machine.py assemble code/wrap.asm /tmp/01U-wrap.bin
python code/machine.py run /tmp/01U-wrap.bin
python code/machine.py assemble code/fuel.asm /tmp/01U-fuel.bin
python code/machine.py run /tmp/01U-fuel.bin --fuel 12  # expected error
```

The full memory checks are in the unit suite. The original loop uses 29 instructions and ends with register tuple (14, 37, 0, 5). The hand trace is data/expected_hand.csv, and data/observed.csv is command-line output. The tests enumerate 65,536 instruction words and compare 202 data vectors with an integer reference. See evidence/test.log.

```bash
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The formats check requires pdftotext. The Lean audit and actual edition hashes are in evidence. The complete fixed trace is checked in the Lean kernel, along with general arithmetic, decoding, branch and store properties. The equivalence checks for concrete Python outputs are tests.
