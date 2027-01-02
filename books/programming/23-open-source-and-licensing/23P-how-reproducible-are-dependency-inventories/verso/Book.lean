import VersoManual
open Verso.Genre Manual

#doc (Manual) "How Reproducible Are Dependency Inventories?" =>
%%%
authors := ["AItoBit"]
%%%

# Inventory the same tree twice

What should a dependency inventory report when the source tree carries a vendored library, an optional feature imports another library, and a generated file imports a third? A directory scanner can see all three even when the default build uses two. A resolution command can answer the default question and still omit a generated file that is not independently a package. Without a precise predicate for the inventory, repeated scans can agree perfectly and remain incompatible across tools.

This project freezes one small Go tree, one Rust tree, and one Python tree. The fixtures make package placement, feature selection, and generated content observable. Query the same snapshots with Go, Cargo, and Python inventory mechanisms and with a pinned Syft directory cataloger. Run the queries twice. Compare per-candidate name and version membership. Then separate disagreements caused by the inventory's scope from an actual failure to reproduce a fixed query. You need a shell, basic knowledge of package manifests, and enough Go, Rust, and Python to run their build or test commands. No fixture downloads dependencies.

# Determine what each tool sees

For Go, approximate the compilation view with the module identities associated with packages returned by `go list -deps`. Run in vendor mode. Default compilation uses the vendored used module and the gen module referred to by a committed generated source. Enabling the extra build tag activates the separate extra module. The manifest and vendor table contain all three even when the tagged source is inactive. Test code also uses the generated import's module. The production inventory query omits tests, so its inclusion is attributable to the generated production source in this fixture.

For Rust, use `cargo metadata` format version one, with an offline lockfile and a resolved graph. Follow dependency edges from the designated root in the resolve graph and report reachable package IDs other than the root. Membership in the workspace describes project organization. It does not establish that a package is a dependency of the root. This distinction matters for local vendored crates that Cargo can treat as workspace members. The default view contains the local vendored rs-core package. The extra feature activates the local optional rs-extra package. A build script emits a Rust file containing a constant; the tests compile and exercise that constant. Copy the actual generated file into a separate location inside the frozen tree, read it in the lab, and inspect how Cargo and the general scanner report its existence. The file is an output of a package's build script. The build does not declare it as an additional package.

For Python, start with the base dependency entries in a local project manifest and extend that set with the declared extra. Compare both with `importlib.metadata` reading a specified on-disk fixture directory. The fixture directory holds py-base and a synthetic py-rendered distribution with generated package content and metadata. The optional py-extra declaration has no matching on-disk metadata. The default manifest omits py-rendered even though the module is readable from the provided fixture search path. This shows why a metadata scan is a report about its search path, with no installation or dependency resolution implied.

Finally run Syft 1.38.0 in directory mode on each fixed snapshot. Its catalogers see a particular source tree and recognize supported evidence formats. Its output need not match any native resolved view. Preserve detected identities beyond the hand-picked candidates in a separate table. A package seen by Syft is evidence that it recognized files consistent with a package. That does not prove runtime use, nor does a missing match prove source absence.

# Make the comparison well defined

The [fixture generator](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23P-how-reproducible-are-dependency-inventories/code/freeze.py) creates all sample manifests, native source, tests, and vendored or metadata files. All package identities and file contents used by the study were authored as test material. The names represent laboratory components rather than public package releases. Run Go tests in default and tag-enabled configurations. Generate and freeze the Cargo lockfile offline, run Rust tests in both feature configurations, and preserve the build-script output. Python tests import the known on-disk example. Then calculate digests over the frozen tree. The scan does not intentionally modify it.

The comparison key is a name and a version inside a named ecosystem. The small Go projection allows one leading v on the version because native module records and scanner records can disagree on that prefix. This is a narrowly defined comparison, not a general normalization rule for package URL, extras, workspace copies, file paths, architecture, markers or versions with aliases. A project that wants placement fidelity must retain those fields in its identity. Keep the [full Syft identity list](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23P-how-reproducible-are-dependency-inventories/data/syft-identities.csv) so a reviewer can inspect outputs not associated with a candidate.

For each candidate record native default inclusion and optional-feature inclusion. For Python also record on-disk metadata inclusion. Then record whether its identity appears in the Syft directory report for that tree. Compare two complete projection passes over the same fixed input tree. Equality over these fields establishes reproducibility for the chosen projection and the two runs. Raw JSON can contain time, tool descriptors and locations, and is not required to have byte-identical serialization. CPU time, IO throughput and package coverage in the wild are outside these observations.

## A counterexample to one universal denominator

Imagine a source tree with an active crate, a declared optional crate, and a generated source file. If the true set is defined as all package declarations, the optional crate belongs. If the true set means packages currently selected by the default feature graph, it does not. If it means all input files observed while building, the generated file can belong even though it has no package record of its own. A disagreement count that treats any of these sets as universal ground truth conflates three different questions.

This experiment fixes the denominator as eight named candidate package identities with explicit roles. The generated Rust source is tracked as a file outside that denominator. The [comparison matrix](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23P-how-reproducible-are-dependency-inventories/data/comparison.csv) deliberately records membership rather than a single accuracy score. Candidate categories are controlled, and membership in some projections is asserted by hand. Syft observations are actual tool output rather than required matches to a particular definition of package. Inspect [the captured binding results](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23P-how-reproducible-are-dependency-inventories/data/native/syft-rust-1.json) and the [tree checksums](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23P-how-reproducible-are-dependency-inventories/data/tree-sha256.txt) when investigating a discrepancy.

# Reproduce from a clean checkout

Run `bash code/check.sh` from the volume directory. It prints Go, Rust, Cargo and Python versions, fetches a fixed Syft release asset and verifies its SHA-256 digest, runs the three sets of language tests, and executes both inventory passes. The Go and Rust steps run without dependency network access. Syft uses the locally materialized snapshot. The [implementation of the projection](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23P-how-reproducible-are-dependency-inventories/code/analyze.py) parses Go module output, Cargo JSON, Python metadata and project declarations, and Syft JSON. The [runtime log](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23P-how-reproducible-are-dependency-inventories/evidence/runtime.log) records the exact executed tooling plus the inclusion matrix.

To inspect components separately, enter the frozen Go folder and run `go list -mod=vendor -deps ./...` for the package list. The main script gives the template used to extract associated module identities. In the Rust folder run `cargo metadata --locked --offline --format-version 1` and again with all features. Use Python's metadata discovery with the explicit fixture site path so the host environment does not enter the comparison. The [native capture directory](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23P-how-reproducible-are-dependency-inventories/data/native/go-default-1.txt) preserves a sample machine-produced view. The fixtures can be regenerated from their sources without asking Syft to execute project code. Testing the builds is a separate controlled step.

For M observed identities and C declared candidates, membership via a canonicalized set can be checked in average order M plus C for hash-based membership. The teaching comparison builds small sets per tool and canonicalizes the Syft views over a tiny fixture. In a production matrix, canonicalize each ecosystem once and audit collisions. Streaming a very large JSON document may be necessary if catalog traversal, parsing, and captured evidence would otherwise exceed memory.

# Verified observations

go candidate example.test/used, vendored. Native default included, open-feature view included, directory scan included.

go candidate example.test/extra, optional. Native default absent, open-feature view included, directory scan included.

go candidate example.test/gen, generated import. Native default included, open-feature view included, directory scan included.

rust candidate rs-core, vendored. Native default included, open-feature view included, directory scan included.

rust candidate rs-extra, optional. Native default absent, open-feature view included, directory scan included.

python candidate py-base, on-disk base distribution. Native default included, open-feature view included, directory scan included. Python on-disk metadata included.

python candidate py-extra, optional declaration. Native default absent, open-feature view included, directory scan absent. Python on-disk metadata absent.

python candidate py-rendered, generated distribution fixture. Native default absent, open-feature view absent, directory scan included. Python on-disk metadata included.

The corpus consists of designed cases, so the observed categories say little about sensitivity to unfamiliar packaging tools or real ecosystems. The result establishes that selected views agreed on repetition and can disagree across semantic boundaries. To test whether generated content is a main source of disagreement, repeat with the Go generated production file removed, leaving the vendor records intact, and with build tests that no longer refer to gen. The prediction is that the default native reachability disappears while a manifest-oriented view can preserve the declaration. Reject the prediction if the native import remains after all source references are removed. For Rust, compare emitting another source file with adding a new declared package and document which output changes each inventory.

# Formal scope and exercises

The [Lean model](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23P-how-reproducible-are-dependency-inventories/lean/InventoryViews.lean) defines a candidate projection as filtering by a membership predicate. `same_observation_repeats` assumes pointwise equality of the input predicates and concludes equality of the projected lists. Function extensionality makes the two filter calls identical. `absent_difference` shows agreement for a candidate when two Boolean observations coincide. The model proves statements about declared and computed membership cases. It does not certify extraction from Go, Cargo, Python or Syft formats. Those parts are checked by execution on the fixed snapshots, and arbitrary version normalization is outside the proof.

## Check the three views before reading the solutions

Exercise one. Find the optional Go candidate that changes between the default and tag-enabled inventories. Find the module referenced from generated source and say whether its inclusion changes under that tag.

Exercise two. Compare Rust's optional crate to its generated stamp file. Explain why membership in the expanded Cargo inventory can change for one but not provide a crate identity for the other.

Exercise three. Find one Python candidate that is declared only when extra is enabled and one that appears only in on-disk metadata. Decide whether either disagreement establishes scanner unreliability.

## Solutions and executable checks

Go's extra module is absent from the default view and included when the extra tag is enabled. The generated production file imports gen in both conditions. `exercise_go` verifies the two comparisons in Lean. Run the Go commands in the harness and compare their reported identities. The fixture tests compile both configurations.

Rust's optional rs-extra crate changes between the two Cargo graphs. The stamp file is generated successfully and checked for the expected constant but has no separate crate identity in either graph. `exercise_rust` certifies the modeled inclusion change for rs-extra and stability of rs-core. The native test covers the generated value and the two Cargo query modes verify the optional behavior.

Python's py-extra is declared in the enabled extra and absent from the on-disk fixture metadata. Py-rendered has metadata on disk and no declaration in either manifest view. `exercise_python` verifies the two mismatches. Inspect both the actual Python projections and the Syft comparison before judging the scanner. The differing membership of two definitions can persist across repeated scans.

# Primary documentation

The [Go modules reference](https://go.dev/ref/mod#vendoring) describes vendor mode. The [Cargo metadata manual](https://doc.rust-lang.org/cargo/commands/cargo-metadata.html) gives the JSON query and feature controls. Python 3.12 documents [metadata discovery](https://docs.python.org/3.12/library/importlib.metadata.html) and its search path behavior. The [pinned Syft release](https://github.com/anchore/syft/releases/tag/v1.38.0) provides the additional directory scanner. The measured environment and executed commands are recorded in the volume.
