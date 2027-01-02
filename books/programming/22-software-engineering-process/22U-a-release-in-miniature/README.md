# A Release in Miniature

Volume 22U, page 26. Git, Python and Bash combine two local versions of a closed-interval library with independent tests, an annotated tag, an archive and installed examples. Lean proves the interval facts separately.

Run `bash code/check.sh` on Linux with Git, gzip, Bash and Python with venv support. See [history](evidence/history.txt), [artifact checksums](evidence/SHA256SUMS), [source archive](evidence/rangeunit-0.2.0.tar.gz), [wheel](evidence/rangeunit-0.2.0-py3-none-any.whl) and [installed result](evidence/installed-example.txt). The original and final projects are under `baseline/` and `project/`. Run `cd lean && lake build` for [the proofs](lean/Intervals.lean). The release uses isolated Git history and makes no package-index upload.
