# 06U · Closures You Can Draw

Page 10 and languages.json require JavaScript and Scheme. Both implement actual nested closures and an independent explicit frame-and-cell model. A small Python fixture driver independently checks exact trace contents. Open code/viewer.html on GitHub Pages or serve the volume directory for the interactive viewer.

```bash
python3 code/check.py --generate
SCHEME=chezscheme python3 -B code/check.py
node code/test_viewer.mjs
python3 -m http.server 8000
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Stop the optional local server before running the separate build commands, or use another shell. The run used Node 24.24.0, Chez Scheme 10.0.0, CPython 3.12.16, Lean 4.19.0, Verso v4.19.0-patch1 and ReportLab 4.4.10. Both native runs matched 280 oracle events. The browser module's parser was exercised in Node. The mathematical proof covers explicit lexical lookup, cell updates and the example closures. The display is a trace reader and does not introspect the native runtimes.

