import VersoManual
open Verso.Genre Manual

#doc (Manual) "Rebuilding Old Releases" =>
%%%
authors := ["AItoBit"]
%%%

# Decide which release claim you can test

Years after a release, downloading the same source is easier than reconstructing the executable someone originally shipped. A source archive, a runnable executable and a byte-reproducible package are distinct objects. This book selects two GNU Hello releases and one GNU sed release from versioned public package manifests. It builds each under a pinned Nix shell and a pinned Docker image, then compares the artifacts. You need a terminal, a basic understanding of C compilers and linkers, and the distinction between file content and metadata.

We reconstruct a small executable from each original source release with a new, controlled recipe. That scope matters. The experiment compares artifacts from repetitions of this recipe and from two distinct environments. It does not claim to reproduce an official upstream binary with unknown build flags. Every recorded comparison identifies its source, tool environment and type of artifact.

# Freeze the sources before building

The release manifest records an upstream URL, digest, executable name and public package reference for every source. GNU Hello 2.10 and 2.12.1 and GNU sed 4.9 supply three inputs. Before extracting any archive, compare its digest to the value derived from the corresponding versioned Nixpkgs package manifest. A mismatch stops the build. A tarball with the right filename and wrong bytes is a different input.

The Docker image is selected by digest. The Nix shell refers to a particular revision of Nixpkgs. Record the compiler, linker, make and tar versions as part of the evidence. The version fields are useful for diagnosis, while the environment identifiers fix more than the version name alone. Docker runs the builds with networking disabled. The Nix shell obtains its tools before invoking the Bash recipe. This setup reduces hidden input variation without asserting that every filesystem read is known.

# Build twice in each environment

For each source and environment, make two empty build directories. Extract the source anew, configure it and compile the declared target. Set the same locale, time zone and timestamp epoch. Use a source prefix map and disable debug information and linker build IDs. These controls reduce possible variation, but different C libraries, compilers and linkers may still produce different executable bytes.

Each resulting program must report the expected release version and pass a simple behavior check. Hello prints the familiar greeting. Sed replaces alpha with beta on an input line. Such checks show that the target can run and perform the chosen operation. They do not establish complete behavioral equivalence or replace the upstream test suite. The script saves the program header table so the ELF loader path and layout can be investigated without relying on the version string.

For each executable, make a tar archive with one canonical relative path for the program. Set entry order, numeric owner and group, archive format and timestamp. Compute and retain the executable and archive digests. Also compare both kinds of bytes directly. If only the archive differed, an executable equality would help direct attention to packaging. If the executable differed, a stable tar recipe would still have different payload bytes to store.

# Separate repeatability and portability

First inspect the Docker repeat and Nix repeat for each source. Each pair repeats the same recipe in its own fixed environment. Next compare one Docker binary and one Nix binary. That comparison intentionally changes more than one environmental component. A different dynamic interpreter path is evidence of a concrete linking difference. It does not establish that the loader path accounts for every differing byte. Retain the header observations and compiler versions, and avoid attributing a mismatch to a single variable without an intervention.

Now change one timestamp without changing the executable. The Bash control recreates a tar archive at a different fixed epoch. It requires the raw archive bytes to differ and the extracted program to match byte for byte. Here there is a single controlled change. The observation shows why a bytewise release test must specify archive metadata. Exact source identity, a passing behavior test and package byte identity answer different questions.

The measurements are twelve builds and nine pairwise comparisons on one x86-64 runner. There are two repeats within each environment and source, so the experiment can demonstrate the observed stability or mismatch. It cannot estimate a broad probability of reproducibility or distinguish all environment effects. A program could depend on a platform detail that never changes within these particular trials.

# Prove the small archive model

The Lean model treats an archive as an exact payload and explicit epoch and owner. Its canonical operation fixes the owner. If the payload and epoch agree, substitution proves that both canonical records agree. This is `equal_inputs`. Conversely, an equality of archives would imply equality of their epoch fields. A stated epoch inequality therefore proves record inequality by `different_epoch`. The payload projection ignores those metadata fields, as `payload_unaffected` shows.

For `executable_difference`, equality of archive records implies equality of their payloads. This separates the mathematical payload argument from the byte encoding of GNU tar. The native timestamp control checks the actual archive and its extracted bytes. The model does not assume anything about gzip headers, arbitrary archivers or compiler determinism. The finite evidence corridor is explicit: source checksum, built target, smoke test, ELF metadata and the two direct byte comparisons.

Comparing and hashing artifacts take work linear in their byte sizes. Building the programs is the most substantial workload, although no timing comparison is part of the study. A larger release archive may require streaming comparisons to bound space. Preserve both the primary equality result and enough package metadata to diagnose differences without rebuilding immediately.

# Exercises and worked solutions

**Count the runs.** How many independent build directories and pairwise comparisons are needed? The solution is three releases times two environments times two repeats, giving twelve builds. Lean declaration `experiment_size` computes the total. Each release contributes two within-environment comparisons and one cross-environment comparison. The Bash table records all nine.

**Change a clock input.** Predict which bytes will change if only the canonical epoch advances by one second. The tar archives differ because they include a timestamp. Their extracted executables agree. The Bash control checks both claims. The declarations `control_example`, `different_epoch` and `payload_unaffected` express the corresponding facts in the record model.

**Inspect a cross-environment mismatch.** If Docker and Nix produce different executables, can normalizing the tar header make their payloads equal? It cannot change the contained executable. Lean declaration `executable_difference` formalizes this implication in the records. Compare the native binary and archive columns, then inspect their ELF headers and compiler versions. Matching smoke-test answers do not erase byte differences.

# Test a causal explanation

Would using identical libc and linker inputs across Docker and Nix remove the observed differences? Supply a single compatible compiler-toolchain artifact to both environments while holding the rest of the recipe fixed. A remaining mismatch refutes the proposed explanation for the affected pair. If the new binaries agree, vary one input at a time to locate the decisive difference. Distinguish controlled interventions from the original cross-environment observations.

Run `bash code/check.sh` to reproduce the experiment and obtain the evidence tables. The [SOURCE_DATE_EPOCH specification](https://reproducible-builds.org/docs/source-date-epoch/) describes a portable timestamp convention. The manifest shipped with this book identifies the upstream source and the versioned package specification for each release.
