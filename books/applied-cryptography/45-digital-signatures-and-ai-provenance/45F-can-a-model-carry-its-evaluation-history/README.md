# 45F · Can a Model Carry Its Evaluation History?

Source specification is page 49 of Programming_AI_Cryptography_2026(1).pdf and the 45F entry in languages.json. Required paths are Python in code/, local Sigstore signing through Cosign in code/experiment.py, and Lean 4 in lean/. The generated book editions are PDF and standalone Verso HTML. The exercise implementations are covered by code/test_graph.py and the decision matrix.

| Component | Recorded version |
| --- | --- |
| CPython | 3.12.16 |
| cryptography | 50.0.0 |
| Cosign | 3.1.7, b885999ed48e497e2d8992e9bb89a3b69eedf687 |
| Lean | 4.19.0 |
| Verso | v4.19.0-patch1, locked in verso/lake-manifest.json |

The linux-amd64 Cosign binary used here has SHA-256 `51c91de4d1a42872db0067b48518175e8cb08f6c1d53c21bdc8cb1c552f53afe`. All public fixtures use disposable laboratory keys. The shell commands assume the volume root and Python 3.12.

```bash
python -m venv .venv
. .venv/bin/activate
python -m pip install -r code/requirements.txt
python -B -m unittest discover -s code -v
python code/graph.py data/current--current.graph.json data/current--current.sigstore.json data/lab.pub data/current.json
python -B code/experiment.py --cosign "$(command -v cosign)" --output /tmp/history45-repeat
cmp data/matrix.csv /tmp/history45-repeat/matrix.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The PDF generator uses ReportLab 4.4.10. The parity check requires pdftotext. See evidence for build hashes and the Lean axiom report. The automated test reconstructs the classifications from signed fixtures independently of rerunning Cosign. The run matched all 22 controls twice, using fresh signing keys on the repeat. The only external input to the offline runtime is the installed toolchain.

The table in data/matrix.csv records experiment outcomes. The Lean library assumes the authentication and shape gates and proves the consequences of exact artifact binding. Correspondence with Python is checked on the recorded cases. No measurement of actual model accuracy was performed.
