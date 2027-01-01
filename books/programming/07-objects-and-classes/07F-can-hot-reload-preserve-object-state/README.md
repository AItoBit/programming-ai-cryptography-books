# 07F · Can Hot Reload Preserve Object State?

An application-level migration of a local editor from one legacy label
field to a title/subtitle pair. Dart and GNU Smalltalk preserve existing
note and queued edit references, convert pending payloads, and reject
ambiguous or stale batches before modifying live state.

[PDF](pdf/07F.pdf) · [Verso](verso/) · [Code](code/) ·
[Lean 4 proof library](lean/Migration.lean) · [Trace](data/expected.csv)

On x86-64 Linux, run `bash code/check.sh` with Dart SDK 3.14.5 and GNU
Smalltalk 3.2.5. The check invokes Dart analysis, JIT execution and native
AOT compilation, then GNU Smalltalk. Optional `DART` and `GST` variables
select the installed executables. For an extracted Smalltalk distribution
set `GST_IMAGE` to its `gst.im` file and make its libraries visible to
the shell. Archive and Debian package digests are in [evidence/](evidence/).
Run `(cd lean && lake build)` using Lean 4.19.0 for the proof audit.
