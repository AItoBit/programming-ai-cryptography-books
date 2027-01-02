# 17U · A Debugger for Your First Interpreter

PDF page 21 and languages.json specify Python. Run `bash code/check.sh` with Python 3.12. It prints the installed version, checks breakpoints, steps, halts, input guards and both recursive outcomes, then writes two JSON Lines traces. Use `python3 code/debugger.py 3 --skip-caller` for the fault. Call `Machine.run({(2, "add")})`, `inspect()` and `step()` from Python for an interactive experiment. The original fixture is in `data/sum3.json`.

[Debugger.lean](lean/Debugger.lean) proves the continuation model with natural-number arguments and checks the worked examples. Build with `lake build` in `lean`. The mathematical model handles suspended addition frames. Runtime stack updates, instruction order and debugger controls are verified by the Python tests. The audit prints the transitive axiom sets. Compile Verso with `lake build manual` and `.lake/build/bin/manual` from `verso` under its pinned manifest. From the volume root run `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json`.

Primary reference: [Python 3.12 debugger framework](https://docs.python.org/3.12/library/bdb.html) for stepping and breakpoint terminology. The teaching interpreter does not implement or invoke CPython debugging.
