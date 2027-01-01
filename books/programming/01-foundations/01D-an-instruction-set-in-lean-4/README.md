# 01D · An Instruction Set in Lean 4

Page 5 of the catalog PDF and languages.json require C and Lean 4. lean/Machine.lean is the exact executable specification from the published 01U revision 24eb4429f5ef550962ebd315052f82b7f8a68848. The new relational semantics and proofs are in lean/Relation.lean. lean/Reference.lean supplies the trace CLI. Python standard-library helpers generate and validate fixtures.

| Component | Version |
| --- | --- |
| Lean | 4.19.0 |
| GCC | 14.2.0 |
| Python | 3.12.16 |
| Verso | v4.19.0-patch1, pinned manifest |
| ReportLab | 4.4.10 |

From the volume directory:

```bash
gcc -std=c17 -O2 -Wall -Wextra -Werror -pedantic code/emulator.c -o /tmp/01D-emulator
(cd lean && lake build)
python code/corpus.py > /tmp/01D-corpus.csv
cmp /tmp/01D-corpus.csv data/corpus.csv
/tmp/01D-emulator data/corpus.csv > /tmp/01D-c.csv
lean/.lake/build/bin/reference data/corpus.csv > /tmp/01D-lean.csv
python code/check.py /tmp/01D-c.csv /tmp/01D-lean.csv
gzip -dc data/observed.csv.gz | cmp /tmp/01D-c.csv
gcc -std=c17 -O1 -Wall -Wextra -Werror -pedantic -fsanitize=undefined -fno-sanitize-recover=all code/emulator.c -o /tmp/01D-ubsan
/tmp/01D-ubsan data/corpus.csv | cmp /tmp/01D-c.csv
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The PDF check uses pdftotext. Evidence records the compiler versions, trace digests, status counts and axiom audit. The Lean proofs concern the step relation and reference model. The C correspondence checks are bounded by the fixture corpus. Diagnostic parsing and execution are separate concerns. The corpus assumes lowercase names and decimal fields.
