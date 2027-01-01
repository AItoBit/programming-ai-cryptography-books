# 05F · Can Data Layouts Adapt During a Query?

Page 9 and languages.json require C++ and Python. The code converts all six logical fields and checks both plans against an independent coordinate oracle. It measures both candidate plans and tests the break-even selector. Python does not use the packed C++ memory representation.

```bash
c++ -std=c++20 -O3 -Wall -Wextra -Werror code/adapt.cpp -o /tmp/05f-adapt
python3 -B code/check.py /tmp/05f-adapt
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

The runner used GCC 14.2.0, CPython 3.12.16, Lean 4.19.0, Verso v4.19.0-patch1 and ReportLab 4.4.10. It rewrites both timing CSV files. Timing totals are sensitive to working-set size, compiler, warm caches and allocation. The Lean theorems prove abstract layout equivalence and the fixed-parameter threshold, rather than equivalence to a specific machine timing.

