# Auditing the Trusted Base of Proof Tools

Catalog 19P, page 23. The required stack is Lean 4, Rocq and Python. The corpus contains a root addition rewrite, an expression compiler and a local dead-store rule. Each has a reference proof in both systems and executable Python observations.

| Tool | Source | Check |
| --- | --- | --- |
| Lean 4 | [AuditCorpus](lean/AuditCorpus) | From `lean/`, run `lake build` |
| Rocq 9.0 series | [proofs](code/rocq) | `bash code/check.sh` compiles and rechecks objects through the official image |
| Python 3 | [exercise solutions](code/exercises.py), [report](code/summarize.py) | `python3 code/exercises.py` and `python3 code/summarize.py evidence/audit` |

Run `bash code/check.sh` from the volume. Use the recorded digest in `evidence/audit/rocq-image.txt` as `ROCQ_IMAGE` to replay the same image. Evidence includes tool versions, exact sample timings, summaries, axiom inventories, Rocq assumption output and object checks. Initialization, I/O and artifact processing are included in measured tool invocation times. Container startup and installation are excluded. The timings are for the stated proof portfolio on one Linux runner.

The meaningful hypotheses and correctness boundaries are in [the Verso manuscript](verso/Book.lean). The [corpus manifest](data/corpus.csv) ties three claims to worked and falsifying examples. [Lean evidence](evidence/lean.log) compiles the library in addition to the per-file audit.
