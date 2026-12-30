# 42F · Can AI Propose Invariants That Lean Can Prove?

An English research laboratory for learning to rank loop invariants and certifying them with Lean 4. It follows page 46 of the curriculum and the matching entry in `languages.json`. Python generates integer-loop fixtures and candidates, fits a lightweight local model, and records its comparison with three fixed baselines. Lean verifies initialization, preservation and the exit implication, then checks the complete theorem for each accepted certificate.

[Read online](https://aitobit.github.io/programming-ai-cryptography-books/books/ai/42-scientific-ai-and-formal-reasoning/42F-can-ai-propose-invariants-that-lean-can-prove/verso/42F.html) · [PDF](pdf/42F.pdf) · [Verso](verso) · [Python](code) · [Lean 4](lean) · [Experiment data](data)

## Reproduce

| Component | Tested version | Entry point |
| --- | --- | --- |
| Synthetic loops, candidate fitting, rank evaluation | CPython 3.12.16, standard library only | [benchmark.py](code/benchmark.py) |
| Independent traces and worked lab solutions | CPython 3.12.16 | [test_benchmark.py](code/test_benchmark.py) |
| Generic mathematical proof and compiled loop certificates | Lean 4.19.0 at `6caaee842e94` | [LoopProof.lean](lean/LoopProof.lean), [Certificates.lean](lean/Certificates.lean) |
| Typesetting from a common document tree | Verso v4.19.0-patch1 at `1cd32e2f2a8d4bf66b53ded8f61ff33916553f0c`, ReportLab 4.4.10 and lxml 6.1.1 | [Verso manifest](verso/lake-manifest.json), [book](verso/Book.lean), [PDF renderer](pdf/build.py) |

Both languages are specified by the curriculum. The book uses no paid service, external model or GPU. The executable experiment and builds used x86-64 Linux on an Intel Xeon Platinum 8573C host.

From this directory, with Lean 4.19.0 on the path:

```sh
checkdir=$(mktemp -d)
python -B code/benchmark.py --out "$checkdir/data" --certificate "$checkdir/Certificates.lean"
diff -r data "$checkdir/data"
cmp lean/Certificates.lean "$checkdir/Certificates.lean"
python -B -m unittest discover -s code -v
(cd lean && lake build)
```

The benchmark expects 18 held-out loops, 338 total candidate attempts across training and test, and 20 audited end-to-end certificates. It runs all thirteen candidates per loop once to obtain proof outcomes, then applies each method's candidate limit to its precomputed ordering. The published tables measure coverage under candidate budgets. They contain no timing or inference-service results.

## Result and scope

At one candidate per loop, the learned ranker and a goal-matching heuristic both certified 12 of 18 held-out loops. All six delayed loops exceeded the affine grammar. At six attempts, trace agreement alone reached 12 of 18. The handwritten piecewise proof certifies a delayed example under an enlarged predicate and does not contribute to any comparison score.

- [Case coefficients and split](data/cases.csv)
- [Stage-by-stage Lean outcomes for each proposal](data/candidates.csv)
- [First certified position for each method](data/placements.csv)
- [Coverage by family and budget](data/coverage.csv)
- [Model weights, seed and receipt checksum](data/model.json)
- [Axiom audit for accepted certificates](data/certificate-audit.txt)

The generated Lean module checks 156 matching exit states from the Python and Lean models, including zero iterations, the first delayed step, and all six delayed loops. These are finite correspondence checks. The general end-to-end theorems concern the Lean model, and the Python-to-Lean emitter and fitting loop are tested software outside that proof. Learner coverage on this synthetic split does not establish performance on arbitrary programs.

## Mathematical claims and hypotheses

| Claim or solution | Declaration | Hypotheses and scope |
| --- | --- | --- |
| Loop head counter and termination argument | [`iterationIndex`](lean/LoopProof.lean#L35) | Initial counter zero and increment by one. An input n gives a decreasing budget n minus k on guarded heads. |
| Soundness of proof obligations | [`invariantAtHead`](lean/LoopProof.lean#L45), [`certifiedExit`](lean/LoopProof.lean#L58) | Verified initial, guarded preservation and exit obligations. Counter at exit equals n. |
| Lab 1, explicit trace and unbounded correctness | [`workedTrace`](lean/LoopProof.lean#L143), [`workedCorrect`](lean/LoopProof.lean#L139) | Worked loop over exact integers with a natural input. |
| Lab 2, rejection witnesses | [`negatives`](lean/LoopProof.lean#L147) | Hypothetical exit with x equal to zero and first two concrete heads of the worked case. |
| Lab 3, delayed drift and repair | [`shortTracesMislead`](lean/LoopProof.lean#L110), [`noAffineSlope`](lean/LoopProof.lean#L114), [`delayedStep`](lean/LoopProof.lean#L68), [`branchCorrect`](lean/LoopProof.lean#L106) | Exact integers. One-step increment changes at old counter two. |
| Lab 4, coverage for a larger attempt budget | [`budgetMonotone`](lean/LoopProof.lean#L155), [`noBudgetWithoutCertificate`](lean/LoopProof.lean#L159) | Natural positions, with zero reserved for failure; larger budget uses the same order. |
| Generated per-loop claims | `proof_c_*` | Static fixture coefficients, exact integer state, natural iteration bound and matching invariant certificate. |

See [proof library](lean/LoopProof.lean), [generated Lean module](lean/Certificates.lean), [Lean build receipt](evidence/lean.log), and [execution receipt](evidence/run.log). Every audited theorem uses only Lean's standard foundational axioms when needed. The corpus includes no unchecked proof placeholders or new axioms.

## Rebuild the editions

Install Poppler for the PDF verification and the locked print dependencies. To rebuild using a clean checkout, the Verso project manifest resolves Git dependencies to exact revisions.

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The [edition receipt](evidence/editions.log) records the checked HTML navigation, PDF parity and file hashes. The manuscript's bibliography identifies the reviewed primary papers and Lean proof-validation documentation.
