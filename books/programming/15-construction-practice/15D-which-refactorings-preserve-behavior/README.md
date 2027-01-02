# 15D · Which Refactorings Preserve Behavior?

Catalog page 19 and languages.json require Java and Lean 4. The lab extracts a checked accumulator region into a helper. It includes generated source, rejected inputs and a deliberate early-return counterexample. Bash is the reproduction wrapper.

- Java: JDK 17 with `javac --release 17`. Run `bash code/check.sh`. The script emits the detected patch version, the fixture results and a representative before/after pair. The authored inputs in `data/regions.tsv` are synthetic.
- Lean: `cd lean; lake build` with Lean 4.19.0. `Extraction.lean` audits each theorem with `#print axioms`. The theorem covers successful checks and the modeled 32-bit accumulator and continuation. The generator-to-Java correspondence is checked on the recorded cases.
- Verso: `cd verso; lake build manual; .lake/build/bin/manual`. The manifest pins the dependencies. From the volume root, run `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json` with lxml, ReportLab and Poppler installed.
- Evidence: `evidence/runtime.log`, `evidence/regions.csv`, `evidence/lean.log`, `evidence/editions.log`. No timing experiment or empirical prevalence estimate is claimed.

## Sources checked 2027-01-02

- Oracle, *The Java Language Specification*, Java SE 17, [chapter 4](https://docs.oracle.com/javase/specs/jls/se17/html/jls-4.html#jls-4.2.2), [chapter 14](https://docs.oracle.com/javase/specs/jls/se17/html/jls-14.html#jls-14.17), and [chapter 15](https://docs.oracle.com/javase/specs/jls/se17/html/jls-15.html#jls-15.17.1).
- Martin Fowler, *Refactoring*, second edition, 2018, [Extract Function](https://refactoring.com/catalog/extractFunction.html). Used for the reference transformation. The narrow calculus in this edition is a teaching model.
- Lean developers, [Lean 4.19.0](https://github.com/leanprover/lean4/releases/tag/v4.19.0). See `verso/lake-manifest.json` for the pinned document stack.
