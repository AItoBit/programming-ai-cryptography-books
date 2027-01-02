# 18M · Engineering a Build Graph

Catalog page 22 and languages.json require Python, Groovy and Gradle. Run `bash code/check.sh` with Python 3.12, Java 17 and Gradle 8.12 on PATH. The Gradle binary distribution's checked SHA-256 is `7a00d51fb93147819aab76024feece20b6b84e420694101f276be952e08bef03`. The application build needs no third-party dependencies and runs offline after installing Gradle. The run logs the actual language and tool versions.

Use `gradle --offline --console=plain -p code/project :app:assembleLab` followed by `python3 code/project/app/main.py code/project/app/build/distribution/bundle.json 4` for a single fresh build. The test copies the project into new directories, edits one source, checks Gradle task states, compares against a clean copy, and removes an input declaration in a separate negative-control copy. Experimental inputs and outcomes are in `data/` and `evidence/`.

Build [Graph.lean](lean/Graph.lean) with `lake build` from `lean` using the pinned toolchain. The proofs treat the three-task graph and exact arithmetic. Gradle input and output snapshot behavior is verified by execution. From `verso` run `lake build manual` and `.lake/build/bin/manual`. From its parent run `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json`.

Primary references: [Gradle 8.12 task inputs and outputs](https://docs.gradle.org/8.12/userguide/incremental_build.html) and [Gradle distribution checksums](https://gradle.org/release-checksums/).
