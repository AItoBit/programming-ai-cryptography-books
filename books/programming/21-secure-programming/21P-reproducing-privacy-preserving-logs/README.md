# Reproducing Privacy-Preserving Logs

Volume 21P, page 25. Java JUL, Python logging and Go slog produce tested projections of twelve synthetic records under two policies. The [fixtures](data/inputs.tsv) include independent expected labels. `bash code/check.sh` checks exact decoded outputs, raw private IDs, rejection and per-policy counts. See [results](evidence/summary.csv), [runtime evidence](evidence/runtime.log) and [the proof model](lean/Redact.lean), reproducible with `cd lean && lake build`.

Underlying Java, Python and Go code is in `code/`. Real logs, production correlation policy, arbitrary input formats, timing and collector access are outside this study.
