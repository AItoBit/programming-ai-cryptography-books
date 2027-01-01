# 02U · One Puzzle, Five Ways

Page 6 of Programming_AI_Cryptography_2026(1).pdf and languages.json specify Python, Haskell, Prolog, Scheme and JavaScript. Each implementation receives the same fixture, computes the complete set and uses the same canonical output contract. Lean is the additional reference and proof library.

| Language | Runtime on record | Executable source |
| --- | --- | --- |
| Python | CPython 3.12.16 | code/solver.py |
| Haskell | GHC 9.6.6, base library only | code/Solver.hs |
| Prolog | GNU Prolog 1.5.0 | code/solver.pl |
| Scheme | Chez Scheme 10.0.0 | code/solver.ss |
| JavaScript | Node.js 24.24.0 | code/solver.mjs |
| Lean | Lean 4.19.0 | lean/Timetable.lean and lean/Reference.lean |
| Editions | Verso v4.19.0-patch1 and ReportLab 4.4.10 | verso/ and pdf/ |

From the volume root, run all solvers, exact comparisons and the negative checker control:

```bash
bash code/run_all.sh
python code/fixtures.py | cmp data/calendars.csv
```

If installed tools use other paths, set GHC, SCHEME or PROLOG when invoking run_all.sh. The default commands and individual results can also be reproduced directly:

```bash
python3 -B code/solver.py data/calendars.csv > /tmp/02U-python.csv
mkdir -p /tmp/02U-ghc
ghc -O2 -Wall -Werror -outputdir /tmp/02U-ghc code/Solver.hs -o /tmp/02U-haskell
/tmp/02U-haskell data/calendars.csv > /tmp/02U-haskell.csv
TIMETABLE_CASES="$PWD/data/calendars.csv" gprolog --consult-file code/solver.pl > /tmp/02U-prolog.raw
sed -n 's/^ROW,//p' /tmp/02U-prolog.raw > /tmp/02U-prolog.csv
chezscheme --script code/solver.ss data/calendars.csv > /tmp/02U-scheme.csv
node code/solver.mjs data/calendars.csv > /tmp/02U-js.csv
(cd lean && lake build)
lean/.lake/build/bin/timetable data/calendars.csv > /tmp/02U-lean.csv
python3 -B code/check.py data/calendars.csv /tmp/02U-{python,haskell,prolog,scheme,js,lean}.csv
gzip -dc data/solutions.csv.gz | cmp /tmp/02U-lean.csv
```

The generator and oracle use the Python standard library. Solvers accept the project fixture grammar of six decimal fields, three availability masks of at most 15, a conflict mask of at most seven and a precedence mask of at most 63. The checker validates the fixture and compares exact ordered rows. evidence/test.log records outputs for 652 calendars, including unsatisfiable cases and a rejected same-count corruption. The kernel-checked claims concern the declared finite constraint model, and the cross-language agreement is checked on the published corpus.

```bash
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The PDF check uses pdftotext. See evidence for the compiler and proof audit and the edition hashes.
