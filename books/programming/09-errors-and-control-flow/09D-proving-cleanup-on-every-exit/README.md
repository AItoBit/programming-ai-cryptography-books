# Proving Cleanup on Every Exit

[PDF](pdf/09D.pdf) · [HTML](verso/09D.html) · [Verso project](verso/)

The assigned language is Lean 4. [Cleanup.lean](lean/Cleanup.lean) defines the interpreter, tagged event checker, and proofs. The source is executable. [Run.lean](lean/Run.lean) checks a finite term corpus and three intentional cleanup faults. The book explains the proof by structural induction and the assumptions for applying it to a real resource API.

- [Native toolchain and executable trace evidence](evidence/runtime.log)
- [Lean axiom dependency audit](evidence/lean.log)
- [Bounded corpus results](data/corpus.csv)
- [Format audit](evidence/editions.log)

Use Lean 4.19.0 and the pinned Verso project.

```sh
bash code/check.sh
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

The theorem is local to the modeled semantics. Acquisitions are successful, finalizers terminate and release their tagged resource, and no asynchronous abort disables a cleanup. A separate trace mutation demonstrates what happens when those assumptions are violated.
