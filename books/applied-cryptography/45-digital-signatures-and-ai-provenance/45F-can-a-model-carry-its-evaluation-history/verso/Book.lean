import VersoManual

open Verso.Genre Manual

#doc (Manual) "Can a Model Carry Its Evaluation History?" =>
%%%
authors := ["AItoBit"]
%%%

45F · Build a signed record of what a model was evaluated on. Check that the reports in that record describe the artifacts you intend to ship.

# The same score can answer a different question

A team is about to release version 7 of a classifier. The dashboard says 94 percent, and the report carries a valid signature. While preparing the release, another engineer replaced the evaluation dataset under its existing version number. The signed report might still be a perfectly valid statement about the old dataset. The release question is different. Does the statement describe the exact model and dataset in today's review?

The project builds two independent checks. First, authenticate the bytes that carry the report. Then check what those authenticated bytes say about the intended artifacts. Cosign signs the graph. Python calls an established signature library and evaluates a small graph policy. Lean proves what follows from a successful graph decision. Each part has a different role, and the laboratory preserves evidence for all three.

You should be able to read JSON, run Python from a shell, and recognize a public key and a content digest. All data are small synthetic fixtures. The reported accuracy is a field in a test record. Building the tracker does not require running a model or obtaining a service account.

# Chapter 1 · Give every claim two endpoints

A report is a vertex with edges to one model and one dataset. Each referenced artifact is a triple of name, positive integer version, and SHA-256 digest. The name says which object the team meant to refer to. The version gives it a human-readable place in the release process. The digest refers to the corresponding file bytes. Replacing an export while retaining its version is detectable if the expected digest comes through the trusted release channel.

The signed graph has a model root, a dataset root, and between one and 128 report vertices. Identifiers are unique within the graph. Reports carry an integer accuracy in basis points, so 9,400 means 94 percent. The allowable range includes zero and 10,000. Using integers makes incidental machine rounding irrelevant to this field. The release policy has the two expected roots. It is provisioned separately from the graph and the bundle.

A graph passes the binding check if each of its roots equals its policy counterpart and each report names exactly those two roots. Suppose report R is in an accepted graph. The checker has checked every report, so R refers to the graph's model and dataset. The root checks equate those roots to the policy's two artifacts. By transitivity, R refers to both policy artifacts. This is the argument implemented in [`acceptedReport`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L40). The membership hypothesis matters. A report obtained from another file does not inherit the result.

For a payload of n bytes and r reports, parsing and hashing each do linear work in their input sizes. For a fixed verification profile the signature primitive has fixed-sized key parameters, plus message hashing. Comparing the bounded fields takes linear work in r, and the duplicate-ID set uses O(r) entries. Python's set operations have expected constant cost under ordinary hash behavior. The process retains parsed data, so this is a bound for an in-memory checker. Bigger graphs need a different resource contract.

## Lab 1 · Draw the graph before running the checker

Read current.json and current--current.graph.json. Draw the two root nodes and the report's edges. Predict what happens if a new model file is labeled with the same version but yields another digest. Why does checking just the two root labels miss a stale report?

Solution. The report in the original graph agrees with both roots and the roots agree with policy. A report that keeps the version but cites the other digest fails artifact equality. Even valid roots cannot tell you whether an attached report references them. Follow both endpoints of each report edge. The complete Python solution is the report loop and root comparison in graph.py, exercised by `test_report_and_root_version_binding`. Lean's [`binding`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L36), [`acceptedReport`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L40) and [`versionOnlyMisses`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L75) establish the conditions and give a concrete same-version counterexample.

# Chapter 2 · Authenticate the exact bytes

The order of operations is part of the design. Start with key material provisioned by the reviewer. Check the bundle format and declared digest, then verify the signature on the graph bytes using the configured P-256 public key. Parse the graph only after these checks. A useful diagnostic distinguishes signature failure from a schema failure and from an authenticated graph with stale endpoints.

The fixture generator writes deterministic JSON, but verification takes the file as it arrives. Adding a newline changes those bytes. RFC 8785 describes a canonicalization scheme for producers and consumers that choose to use it. This lab does not canonicalize a received graph. It compares the digest and verifies the signature against the same byte string. Equality of two parsed objects cannot undo a byte alteration.

Sigstore provides bundle formats for several trust profiles. This lab uses Cosign 3.1.7 with a generated local key, an explicitly supplied verifier key and an empty service configuration. That makes it reproducible offline after installing the tools. The bundle's own key hint does not control trust. The checker accepts the named bundle version and verifies the local message-signature profile. Enrollment, timestamp evidence and log inclusion are independent policy decisions requiring a different verifier profile.

We use a small closed JSON schema, including duplicate-name rejection when parsing objects. Bounds apply to payload bytes, version numbers, report count and metric values. Signature success can occur on an empty report list or a duplicate report identifier. Those examples proceed past authentication and then fail the application schema.

## Lab 2 · Change one layer at a time

Run the CLI on the accepted fixture. Save a second copy with a newline appended, reuse the bundle, and predict the output. Try the unmodified graph with other.pub. Finally try the signed no-report case. Which operations should produce the same class of failure?

Solution. The changed bytes fail the digest and authentication checks. The unrelated public key checks a signature under the wrong key and also gives signature-failure. The empty report case was signed with the trusted lab key. It passes signature verification and then returns malformed. The executable Python examples are `test_exact_bytes_and_key` and `test_schema_and_empty_reports`. In Lean, [`requiresAuthentication`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L51) and [`requiresShape`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L54) express the two gates, and [`emptyRejected`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L57) checks the missing vertex case in the abstract model.

# Chapter 3 · Try to attach the wrong history

The baseline experiment is a four-by-four matrix. Independently for the model and for the dataset, a report can cite the current artifact, an older version with the current digest, other content under the current version, or both mismatches. The signed roots in this matrix are the release's intended roots. The predeclared rule is that only current/current should pass. The generator signs all matrix cases, then the verifier runs on every resulting bundle.

An additional signed graph has one current report alongside one stale report. This tests whether the checker accidentally accepts after seeing a single good vertex. Another signed graph has an older model root and an internally consistent report. Its failure tests the distinction between internally consistent history and history for the selected release. The other four controls check duplicate identifiers, the empty case, the byte mutation and the different public key.

Both executions, with separately generated laboratory keys, matched all 22 expected decisions. Each run recorded one accepted, 17 stale, two malformed and two signature failures. The CSV rows are identical across runs. The public fixtures and the first run's classifications are included. A repeat runner obtains new signatures, so its bundles will differ even with the same graphs. The division into classes is the reproducibility target.

These observations cover synthetic replacements along deliberately chosen dimensions. There is no population of realistic model updates sampled here, so an error rate or confidence interval for deployment would lack a sampling basis. The table also does not predict trust in a signer or the quality of its evaluation. A proper comparison for another profile would state which changes are semantically stale, how the latest policy reaches the verifier, and how disagreements will be investigated.

## Lab 3 · Explain the old root and a mixed graph

One graph consists of an old root, a current dataset root and reports exactly about those two artifacts. A second graph has two current roots and a report pair where only the first is current. Predict both decisions under the existing policy. Then say under what policy the first graph can pass.

Solution. The old root conflicts with the provisioned policy even though its internal edges match. The mixed graph has a stale report and the all-reports check rejects it. If a reviewer deliberately supplies a policy containing the old root and the graph has no other defects, it becomes current relative to that policy. The Python matrix runner builds both cases. Lean's [`staleRejected`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L60) uses the contrapositive of the accepted-report property, and [`mixedFixture`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L79) exhibits the mixed case. A trusted, up-to-date release policy is an assumption shared by the proof and experiment.

# Chapter 4 · Make the result reviewable

A research record should identify the producer, its tool versions, the policy snapshot, the graph bytes, the exact verifier and the individual case decisions. The files in data and evidence give all of these for this local run except for the disposable private keys, which are unnecessary for verifying existing fixtures. The profile and both public keys are preserved. The current policy reproduces the SHA-256 digest of the two included toy files. The automated test rehashes them.

The graph format in this project is a simple custom wire format. in-toto's Statement v1 offers a standardized way to identify subjects by digest and attach an attestation predicate. Adopting it would preserve the distinction between the external policy, the signed subject data and the evaluator's statement of results. When mapping fields, check whether both endpoints are independently available to the verifier and when an omitted endpoint becomes an invalid predicate.

The Lean project builds a small model of this design. It treats the results of authentication and shape checking as inputs. It proves facts about exact endpoint binding and stale-report rejection from those inputs. The Python tests provide evidence that concrete fixture outcomes correspond to the model. They are not a machine-checked refinement of the parser or the cryptographic library. Separate verification or a formal refinement argument would be needed for such a statement.

## Lab 4 · Design a falsifiable migration test

Suppose a project begins storing release policy snapshots in an independently managed registry. Specify an experiment that could falsify the claim that old evaluations are always rejected after a policy update.

Solution. Freeze a signed graph that passed under snapshot A. Produce snapshot B replacing one artifact's digest, leaving its display name and version unchanged. Run the exact same signed graph against both snapshots using the same provisioned key. It should be accepted under A and stale under B. Compare the full decision records. If it is accepted twice, either the verifier used the wrong snapshot or it failed a binding check. If both are rejected, the experiment did not establish a valid baseline. The current suite's signed old-root and same-version cases exercise these transitions against a fixed provisioned policy. [`currentFixture`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L73), [`versionOnlyMisses`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L75) and [`staleRejected`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45F-can-a-model-carry-its-evaluation-history/lean/GraphProof.lean#L60) give the corresponding modeled checks. To study freshness of registry snapshots, add independently obtained snapshot identities and a client-side record of the chosen snapshot.

# Reproduce the edition

Install Python 3.12.16 and cryptography 50.0.0. From the volume root run `python -B -m unittest discover -s code -v`. To repeat the signing experiment, install Cosign 3.1.7, then run `python -B code/experiment.py --cosign /absolute/path/to/cosign --output /tmp/history45-run`. Compare /tmp/history45-run/matrix.csv with data/matrix.csv. Use the commands in README for the theorem and Verso builds. The pinned manifests and the logs identify the tools and generated artifacts.

# Primary references

[Sigstore, Signing Blobs](https://docs.sigstore.dev/cosign/signing/signing_with_blobs/) describes the signing workflow. [Cosign 3.1.7](https://github.com/sigstore/cosign/releases/tag/v3.1.7) is the executable used for the fixture run. [RFC 8785, JSON Canonicalization Scheme](https://www.rfc-editor.org/rfc/rfc8785.html) describes canonicalization for systems that require it. [in-toto Attestation, Statement v1](https://github.com/in-toto/attestation/blob/main/spec/v1/statement.md) specifies the subject-and-predicate envelope. [Lean Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proof toolchain used here.
