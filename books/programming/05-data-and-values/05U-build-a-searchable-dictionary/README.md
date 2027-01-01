# 05U · Build a Searchable Dictionary

Page 9 and languages.json specify Python and C++. Both implement a sorted array, hash set and trie. The fixtures store all source words, queries, and prefixes plus exact benchmark results.

```sh
python3 code/fixture.py
c++ -std=c++20 -O2 -Wall -Wextra -Werror code/dictionary.cpp -o /tmp/05u-dictionary
PYTHONHASHSEED=0 python3 -B code/check.py /tmp/05u-dictionary /tmp/05u-raw.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

The run used CPython 3.12.16 and GCC 14.2.0, Lean 4.19.0, Verso v4.19.0-patch1 and ReportLab 4.4.10. All dictionary implementations use their language standard libraries. The measured corpus is deterministic and artificial. Raw times will vary. Python traces allocation retained during construction while the C++ counter measures live requests made by its index containers. Both runtimes are tested on full membership and exact ordered prefix outputs, with results and proof scope recorded under evidence/.

