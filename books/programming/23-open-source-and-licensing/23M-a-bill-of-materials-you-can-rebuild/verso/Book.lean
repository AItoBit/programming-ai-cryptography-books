import VersoManual
open Verso.Genre Manual

#doc (Manual) "A Bill of Materials You Can Rebuild" =>
%%%
authors := ["AItoBit"]
%%%

# Start with an inventory someone can check

A release engineer receives a spreadsheet with the names of five dependencies. A second team finds seven installed package records. Two records share a name and a version, and one of the twins has no license field. Deduplicating by name can make the spreadsheet look complete while erasing precisely the record that needs attention. A useful bill of materials needs an identifiable source, a counting rule, and a way to keep uncertainty visible.

This project builds a versioned snapshot from npm package-lock version 3 and Python distribution metadata. Python reads the native formats and emits a normalized ledger and an SPDX 2.3 document. SQLite reconciles the ledger against a hand-labeled fixture and generates a review queue. An independent official JSON Schema check verifies the document's structure. The Lean library covers record identity on the worked cases, the license decision model, and the counting audit. To reproduce it, you need Python, SQLite, basic SQL grouping, and an understanding of files and directories.

# Freeze the question and the sources

The two ecosystems supply different answers before normalization. An npm lockfile records dependency placements for resolution. A Python distribution metadata directory describes an installed distribution record, or in our fixture a captured stand-in for one. Neither source is a list of files actually loaded by a running program. The npm root is the application, and this exercise inventories dependency placements only. A placement marked optional can appear even if that package is absent on a particular platform. The Python input excludes any unrecorded file a developer put on the interpreter search path.

In npm, take the key in the packages map as the locator. The closest package directory at the end of the locator provides the name when the optional name field is absent. For a scoped name, keep the scope and package together. Reject unsupported workspace and link records rather than infer a version from a local path. In Python, use the distribution metadata directory name as the locator and read Name and Version from its METADATA headers. Normalize Python names by lowercasing and replacing runs of hyphen, underscore, or dot with one hyphen. Normalizing a display name does not change the locator.

The normalized identity is the ecosystem plus the locator. Keep package name and version as attributes of that identity. These rules intentionally preserve two npm placements of the same package and version. One may contain different declared metadata. A comparison that wants unique name and version pairs can compute a second, clearly labeled projection after collecting the placement-level evidence.

# Walk the fixture before running the exporter

The npm fixture contains board, its nested placement of chime, a root-level optional chime, and local-demo. The root application record is skipped. Board declares MIT. The nested chime lacks a license field, while the root-level twin declares Apache-2.0. Local-demo points at a prose notice instead of declaring a license token in this profile. There are four dependency placements and two decisions requiring review.

The Python fixture contains Tiles, Sky_View, and wheel_lab. Name normalization gives tiles, sky-view, and wheel-lab. Tiles declares MIT as a License-Expression. Sky_View has an older free-text License field. Wheel_lab has neither. The exporter preserves one recognized expression and sends the other two records to the review queue. The [hand-labeled CSV](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/code/fixtures/expected.csv) states the expected classification for all seven records. It is a synthetic input chosen independently of the normalization code.

Missing means the relevant declaration is absent or blank. Legacy means a Python free-text field exists without a supported expression. Unsupported means a nonempty field exists outside the two identifiers defined by this teaching profile. A perfectly valid SPDX compound expression is still unsupported by our implementation. The review label preserves this distinction. The program does not turn free text into a legal conclusion or validate the license applicable to any third-party code.

# Map the inventory to SPDX

Use distinct SPDX package identifiers for placement rows. The program sorts the rows by ecosystem and locator before assigning sequential document-local identifiers. Reordering input records cannot change the output ordering or identifier assignment. Editing the record set can renumber identifiers. Use the stable locator in the CSV for comparisons across snapshots instead of treating the document-local identifier as permanent. The document namespace incorporates the digest of the normalized ledger and serves as a content-dependent identifier for this teaching snapshot.

For a recognized declaration, set the declared license to the supplied identifier. For missing, legacy, or unsupported input use NOASSERTION with a reason in the package comment and on the review ledger. The concluded license remains NOASSERTION even when the supplied declaration was recognized. The program has made an inventory classification without reviewing package contents or compliance. It sets filesAnalyzed to false because it did not walk the distributed files. DESCRIBES relationships connect the document to emitted packages. This project does not generate dependency edges or claim to cover runtime module imports. The document timestamp is the fixed fixture snapshot time, not a claim about when a dependency was published.

# Reconcile the sources and test the boundary

From the volume run `bash code/check.sh`. The [Python exporter](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/code/inventory.py) and [unit tests](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/code/test_inventory.py) exercise input readers, duplicate identities, unsupported variants, and deterministic serialization. The SQLite script imports the generated ledger and the hand fixture separately into tables. It rejects duplicate identities and an invalid pairing of declaration and decision. It compares both set differences and the row counts. Equal total counts alone would accept the wrong rows. Comparing set differences in both directions identifies missing and extra rows. Because the observed table enforces unique placement keys and the fixture has one row per key, this proves agreement for this execution's ledger.

The script downloads the SPDX schema at a fixed upstream revision and verifies its Git blob identity before checking the [generated document](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/data/bom.spdx.json) with Draft 7. This is schema conformance on one artifact. It does not determine whether origin claims are true or establish package-license compatibility. The [SQL implementation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/code/review.sql), [normalized inventory](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/data/inventory.csv), [review queue](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/data/review.csv), and [runtime log](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/evidence/runtime.log) connect reported counts to executable checks. The official schema is a separate dependency. No npm or Python packages from the synthetic fixture are installed.

With N records the read and field selection are linear in input bytes. Sorting for serialization is order N log N, plus the cost of comparing string keys. The SQL primary key detects conflicting locators during import, and the database planner can materialize set comparisons. The file inputs and ledger fit in memory in this version. A larger inventory can stream normalized rows into a database with indexed keys, then export in stable collation order. Establish that the new index and collation reproduce the same normalized ordering before comparing document bytes.

## State what the proof library covers

The [Lean source](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/lean/Inventory.lean) maps optional declarations to a declared, missing, legacy, or unsupported decision. `missing_requires_review` splits on the presence of the legacy flag. `unsupported_requires_review` computes the unsupported case. `audit_conserves` says declared plus reviewed equals the list length. In its induction, an additional record increases exactly one of those counts and adds one to the list length. `nested_distinct` checks different locators for the two chime placements. The proofs concern data and arithmetic models. Python's input parsing, JSON encoding, and SQLite's execution are verified by the tests and schema checks instead of a machine-checked translation.

# Actual fixture results and research question

The rebuilt inventory contains seven placement records. The npm inventory has four records and two review decisions. Python has three records and two review decisions. The official schema accepted the generated document. The exact [SQL totals](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/data/totals.csv) and published [runtime evidence](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/23-open-source-and-licensing/23M-a-bill-of-materials-you-can-rebuild/evidence/runtime.log) record these checks. The counts describe deliberately constructed cases and carry no inference about the prevalence of missing metadata in public packages.

A falsifiable follow-up would compare the same pinned dependency tree before and after platform-specific installation. Predeclare a set of optional dependencies and an offset-free installed environment, record which records are activated on each platform, and compare lockfile placements with installed metadata. The prediction is that at least one optional placement can remain in the lockfile while absent from one installation. A controlled fixture in which all declared optional items install on both platforms would fail to demonstrate that prediction. Platform choice and dependency manager version are experiment variables, not facts inferred from the lockfile alone.

# Exercises and worked solutions

## Try the reconciliation yourself

Exercise one. Identify the two chime records and decide whether one may be deleted before checking the license declaration. Compare the result with a view grouped by name and version.

Exercise two. Classify each Python fixture record. Then classify a recognized compound expression in the two-identifier profile and explain why calling it missing would harm the audit.

Exercise three. Derive both ecosystem totals and their review counts. Explain why an equally sized ledger with a changed locator should fail and how to test the published document's structural validity.

## Solution to the identity exercise

The two chime rows share version 1.4.1 and have different locations. Removing one before inspecting the declarations would lose either a review item or the recognized Apache-2.0 record. `nested_distinct` computes the location comparison. The Python tests check two distinct SPDX identifiers, and the SQL key and fixture comparison preserve both rows. A name-version grouping compresses them after classification, at which point it must carry the disposition of both locations if it is used to plan review.

## Solution to the metadata exercise

Tiles is declared, Sky_View is legacy, and wheel_lab is missing. A nonempty compound expression outside the profile is unsupported and enters the review queue for a different reason. The executable tests inspect each distinction. `fixture_python` proves the Python aggregate from the three modeled decisions. `missing_requires_review` and `unsupported_requires_review` show that these distinct labels still require review.

## Solution to the audit exercise

The npm partition is two declared plus two review. The Python partition is one declared plus two review. `fixture_npm`, `fixture_python`, and `audit_conserves` give the concrete and general counting results. An altered locator changes the row identity even when the count is unchanged, and a two-way SQL difference rejects it. Running the project verifies the SPDX schema separately. A passing schema gives confidence about document shape without settling the package facts behind it.

# Sources

The SPDX 2.3 specification describes [package information](https://spdx.github.io/spdx-spec/v2.3/package-information/) and publishes a [revision-pinned JSON Schema](https://github.com/spdx/spdx-spec/blob/aadf3b0b8dbbabdb4d880b0fc714255fea436ff7/schemas/spdx-schema.json). Consult npm 10 [package-lock documentation](https://docs.npmjs.com/cli/v10/configuring-npm/package-lock-json/) for the packages table and lockfile versions, and the Python Packaging Authority's [Core Metadata specification](https://packaging.python.org/en/latest/specifications/core-metadata/) for License-Expression and legacy License fields. The log records the observed Python, SQLite, and validator versions.
