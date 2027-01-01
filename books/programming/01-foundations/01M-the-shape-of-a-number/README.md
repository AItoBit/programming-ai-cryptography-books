# 01M · The Shape of a Number

Page 5 of Programming_AI_Cryptography_2026(1).pdf and the 01M entry in languages.json specify C and Julia. Both implementations run all lab experiments on the same input. Python is an additional fixture and validation tool. Lean models exact arithmetic, selected rounding grids, and the reference precision bound.

| Component | Version and location |
| --- | --- |
| C | GCC 14.2.0, C17, code/dot.c |
| Library used by C | GMP 6.3.0 |
| Julia | Julia 1.12.5 with its MPFR 4.2.2, code/dot.jl |
| Validation | CPython 3.12.16, standard library, code/test_lab.py |
| Proofs | Lean 4.19.0, lean/DotProof.lean |
| Verso | v4.19.0-patch1, dependency manifest in verso/ |
| PDF generator | ReportLab 4.4.10 |

The recorded CPU is AMD EPYC 9V45, Linux x86-64. The Julia Linux glibc x86-64 archive checksum is `41b84d727e4e96fbf3ed9e92fa195d773d247b9097f73fad688f8b699758bae7`. Install GCC and the GMP headers and library using the version-matched development packages. No Julia dependencies outside the standard distribution are needed. Run from the volume root.

```bash
gcc -std=c17 -O2 -fno-fast-math -ffp-contract=off -Wall -Wextra -Werror code/dot.c -lgmp -lm -o /tmp/01M-dot
/tmp/01M-dot --version
JULIA_NUM_THREADS=1 julia --startup-file=no code/dot.jl --version
python code/fixtures.py > /tmp/01M-fixtures.txt
cmp /tmp/01M-fixtures.txt data/cases.txt
/tmp/01M-dot data/cases.txt > /tmp/01M-c.csv
JULIA_NUM_THREADS=1 julia --startup-file=no code/dot.jl data/cases.txt > /tmp/01M-julia.csv
cmp /tmp/01M-c.csv /tmp/01M-julia.csv
cmp /tmp/01M-c.csv data/c-results.csv
python -B code/test_lab.py --c /tmp/01M-dot --julia "$(command -v julia)"
```

For the optimization control, repeat the build using `-O0` in place of `-O2`. C chooses round-to-nearest and checks the binary64 layout and subnormal operations. Julia uses its default Float64 rounding without fast-math annotations and checks preservation of subnormals. The 136 comparisons and nine negative controls are recorded in evidence/test.log. The exact references are GMP rationals and 4,608-bit MPFR. The reported errors use exact rational comparison against the dot product of the stored operands. There are no performance claims from these fixtures.

```bash
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The formats check requires pdftotext. See evidence for the theorem audit and edition hashes. The Lean kernel checks the arithmetic bounds and the stated local rounding models. Cross-language tests and the independent oracle connect the mathematical claims to the recorded fixture outputs.
