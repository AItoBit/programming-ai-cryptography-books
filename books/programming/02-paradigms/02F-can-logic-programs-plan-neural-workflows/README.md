# 02F · Can Logic Programs Plan Neural Workflows?

Page 6 and languages.json specify Prolog and Python. Both implement the same exact and greedy serial planners on bounded synthetic dependency graphs. Lean is the additional finite model and proof library. The process-CPU measurements were taken with GNU Prolog 1.5.0 and Python 3.12.16 on Linux x86-64. Lean 4.19.0, Verso v4.19.0-patch1 and ReportLab 4.4.10 build the edition.

```bash
mkdir -p /tmp/planner02f/results
python -B code/fixtures.py | cmp data/graphs.pl
for mode in exact first greedy; do
  python -B code/planner.py data/graphs.pl "$mode" 7 > "/tmp/planner02f/results/python-$mode.csv"
  PLANNER_GRAPH="$PWD/data/graphs.pl" PLANNER_MODE="$mode" PLANNER_REPS=7 \
    gprolog --consult-file code/planner.pl > "/tmp/planner02f/results/prolog-$mode.csv"
done
python -B code/check.py data/graphs.pl /tmp/planner02f/results /tmp/planner02f
python -B code/check.py data/graphs.pl data/observations /tmp/planner02f/saved
gzip -dc data/expected-complete.csv.gz | cmp /tmp/planner02f/expected-complete.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

A graph term contains its numeric ID, capacity, output sizes and one dependency mask per task. Indices start at zero. The Prolog program reads data terms and never executes them. Outputs are a line per graph, containing a list of complete plans in lexical order. A dash denotes one empty plan, while no list content denotes no plan. Exact enumerates the complete set. First returns the lexicographically first feasible result or no plan. Exact and greedy have different contracts. Greedy returns at most one plan and makes no completeness claim.

CPU-time samples cover search and construction of result lists, excluding input, process startup and emission. Native Prolog reports milliseconds, converted to nanoseconds for a common column. A zero means the interval fell below the timer resolution. The held-out graphs were generated after fixing the greedy rule and are deterministic synthetic examples. There were no GPU experiments. Proofs concern the finite model. The executable correspondence checks concern the 44 supplied fixtures. The PDF parity check requires pdftotext.
