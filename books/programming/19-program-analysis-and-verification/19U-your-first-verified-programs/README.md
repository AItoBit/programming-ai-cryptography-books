# 19U · Your First Verified Programs

Catalog PDF page 23 and languages.json require Lean 4. Use Lean 4.19.0 and run `bash code/check.sh`. The only algorithm implementation is Lean. The Bash entry point builds the same proof library used by the executable and runs `code/Main.lean`. The representative walkthrough cases are in `data/cases.tsv`. The runner logs versions, axioms and all evaluated assertions. From `lean`, `lake build` compiles [Verified.lean](lean/Verified.lean). The model proves bounds and membership over lists. Insertion's ordering claim requires a pairwise ordered input list. Search uses equality on natural numbers.

To build the pinned Verso project, run `lake build manual` and `.lake/build/bin/manual` in `verso`. From the volume root run `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json`.

Primary reference: [Lean 4.19 Linked Lists](https://lean-lang.org/doc/reference/4.19.0/Basic-Types/Linked-Lists/). The examples here define their own algorithms and include kernel-checked proofs.
