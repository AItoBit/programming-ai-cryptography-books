import VersoManual

open Verso.Genre Manual

#doc (Manual) "Reproducing Post-Quantum Interoperability" =>
%%%
authors := ["AItoBit"]
%%%

47P · Compare independent library calls on published ML-KEM and ML-DSA fixtures. Preserve the encodings, expected outcomes and provider identities so someone else can rerun the evidence.

# Define interoperability before counting it

Two implementations can agree and still be wrong. If both reject a valid signature because the transport lost its context, their agreement tells you about the integration's shared mistake. A conformance run needs an external expectation in addition to the two observed outcomes. It also needs a narrow description of what each result means.

This book uses published NIST ACVP sample vectors. The key establishment track compares decapsulation bytes produced by OpenSSL 3.5.10 and the SunJCE provider from Eclipse Temurin 25.0.5.1+2. The signature track compares OpenSSL with Bouncy Castle 1.83 on the same Java runtime. Python loads the fixture records, constructs the standard key containers, runs both paths and compares outputs with the NIST values. Java implements only the calls to established APIs. Lean checks the arithmetic and the accounting rules.

You need familiarity with bytes, hexadecimal, command-line tooling and basic public-key terminology. The labs proceed from a single test case to a matched report and then to a replication plan. The secure algorithms, entropy generation and internal key calculations stay inside the named libraries.

# Chapter 1 · Preserve the fixture identity

A fixture is a published record with inputs and an expected result. The upstream corpus keeps prompts and expected results in separate files. The protocol pairs their records by test group and case identifiers. Array ordering is not a contract. The included extractor checks that both sides contain the same case IDs and joins them by number. It refuses a group with the wrong parameter set or operation.

This edition includes the entire selected ML-KEM-768 decapsulation group, ten records, and the entire pure external ML-DSA-65 verification group, fifteen records. Other parameter sets, prehash and internal signing interfaces are outside this selection. The local cases use the same pinned records with exactly one input condition changed. They have their own labels and do not count toward the official sample totals.

The fixture archive contains sample keys and outcomes already published by NIST. It contains no keys created for deployed systems. The published key bytes are laboratory inputs only. The suite places per-case transient files in a temporary directory and does not record newly generated secrets. The compact archive is lossless. If you have the two upstream JSON pairs for the pinned source revision, rerun the extractor and compare decompressed records. The expected outputs remain traceable to the official records rather than to either tested provider.

## Lab 1 · Distinguish agreement from correctness

Take a signature fixture whose expected verdict is true. Imagine that both providers reply false. Does that count as a pass? Identify another reason to reject a run before looking at the observed verdicts.

Hint. The case identifier binds the input to an independent answer. Check that the dataset actually describes the intended operation.

Solution. Both providers agree and both disagree with the official result, so the case fails. A missing case identifier or a changed parameter set also invalidates the comparison. The Python extractor checks both documentary conditions. Lean's `agreementIsNotCorrectness` constructs the Boolean example. Its `matchIff` theorem states that a passed row agrees with its published answer separately for each provider.

# Chapter 2 · Give the provider the format it actually accepts

A raw key value is not generally what a library expects when it asks for a DER-encoded key. The encoding needs an object identifier that specifies the algorithm, the correct ASN.1 container and the original raw key bytes. Here the algorithm identifier has no parameters. The fixture's raw bytes remain unchanged inside the container.

The ML-KEM vector supplies an expanded decapsulation key of 2,400 octets. RFC 9935 defines an expanded-key encoding as an OCTET STRING. The helper places this inside the private-key OCTET STRING of the PKCS #8 container. The ciphertext remains a separate 1,088-byte file. Each provider uses its API to produce a 32-byte result. In the Java path, KeyFactory imports a PKCS8EncodedKeySpec and SunJCE's KEM creates its decapsulator from that key. In the OpenSSL path, pkeyutl reads the DER key and writes the output under the secret option. The harness compares all returned bytes to the recorded NIST result, independently for each provider.

The ML-DSA vector supplies a raw public key of 1,952 octets, the message, a binary context and a 3,309-byte signature. RFC 9881 describes the SubjectPublicKeyInfo container. The BIT STRING holds the exact key octets after a zero unused-bits byte. Bouncy Castle receives that container through an X509EncodedKeySpec. The signature checker receives the same message and context through its public API. OpenSSL receives the arbitrary context octets through hexcontext-string. A context with nonprintable bytes is not interchangeable with its textual hex representation. The Python harness uses hex only as a transport syntax.

The helper writes just a few fixed shapes. Its DER length rule uses the short form for payloads below 128 bytes and the minimal long form above that boundary. The helper does not parse arbitrary input containers; it assembles only the two key sources described here. Its work is linear in the copied payload size. For a fixture investigation, log the exact OID choice, operation, expected dimensions and container variant. Comparing only key lengths would not reveal that a raw key was passed to an API expecting a structured container.

## Lab 2 · Work the encoding boundary

What changes in the encoding of an OCTET STRING when the payload grows from 127 bytes to 128? What length prefix, excluding the tag, describes the 2,400-byte expanded key?

Hint. Use the minimal length octets. The high bit of the first octet distinguishes the short form from the long form.

Solution. The 127-byte length is one octet 0x7F. Length 128 is represented by 0x81 0x80. The number 2,400 is hexadecimal 0x0960, so its length encoding is 0x82 0x09 0x60. The Python function `tlv` produces these values and the independent unit test checks the concrete encodings. Lean's `derLengthBoundary` checks the corresponding counts of length octets. The proof concerns this range of the length model and does not certify a general ASN.1 decoder.

# Chapter 3 · Interpret the two kinds of answer

On the decapsulation path a return value alone does not settle whether the observation matches the test. Read exactly the returned bytes and compare them to the independent answer. When a ciphertext has the wrong size, both integrations here fail the operation. The negative control drops the last byte from one published ciphertext. It tests the external input boundary, not the behavior for every same-length ciphertext. Do not generalize this observation to the internal implicit-rejection behavior of the standard.

The OpenSSL command can leave an empty output file when the call fails. File existence is therefore insufficient as a success check. The harness creates a distinct work directory for every case and checks exit status before inspecting a successful output. For the short-ciphertext test, a failure status with no delivered bytes satisfies the control. Java emits a distinct diagnostic at the API failure boundary. Setup errors such as an unavailable provider are checked separately from the recorded fixture result.

On the signature path the comparison is Boolean. A true result means that the selected strict inputs were accepted by that provider. A false result is expected for twelve of the fifteen published records. It is a pass when the published expected result is also false. The extra context control keeps the public key, message and signature from a passing record and changes only the context. This tests that both public APIs receive and use the intended context. Each IO path reports normalized values and refuses to treat a missing Java or OpenSSL invocation as a signature result.

## Lab 3 · Diagnose an empty file and a changed context

The OpenSSL command fails and the output file exists with zero bytes. Can the runner report a 32-byte known-answer match? Then change the context on one valid signature and predict the result when all other fields are held fixed.

Hint. An output artifact can belong to an unsuccessful process. Context is part of the signature interface even when the message is unchanged.

Solution. The failed command returns no usable secret. Classify this as rejection for the deliberate size control and as a provider error for any expected-output fixture. The changed context produced false on both signature paths. The control rows appear separately in the published CSV. `truncatedShape` in Lean confirms that 1,087 ciphertext bytes violate the test dimension, and `matchingImpliesAgreement` proves what follows from two matches to the same expected outcome. Neither theorem derives a cryptographic result from an encoding alone.

# Chapter 4 · Record and replicate the trial

Use the included Java source, the pinned Bouncy Castle JAR and OpenSSL 3.5.10. The Python runner checks the JAR hash before compiling its bridge. Call it from the volume directory with the listed executables available. The README records the exact versions, URLs and expected outputs.

```
python -B -m unittest discover -s code -v
python -B code/suite.py --jar /path/to/bcprov-jdk18on-1.83.jar \
  --output output.csv
diff -u data/results.csv output.csv
(cd lean && lake build)
```

The published run compared 10 decapsulation results and 15 signature verdicts. Both paths matched all expected values. The 15 signature vectors included 3 expected accepts and 12 expected rejects. Both local controls also behaved as specified. The archived CSV records one row per case with one expected answer and two provider outcomes. For decapsulation the outcome Boolean denotes exact equality with the expected bytes. For the malformed-length control it denotes successful detection of rejection. Column interpretation therefore depends on the case kind.

For N fixture rows the orchestrator does O(N) process invocations per provider and keeps one row per observation. Within a row, parsing hex and comparing results are linear in the byte counts supplied. Costs inside the providers depend on the selected algorithms and their implementations, and we did not measure them. The report contains functional outcomes on a defined corpus. It gives no estimate of production latency, side-channel behavior or full certification.

## Lab 4 · Audit aggregation

Given all 27 observations, compute official decapsulation and signature pass counts without adding the two local controls. Then consider an update that changes a Java result but leaves the corresponding OpenSSL result unchanged. What comparison would surface the problem?

Hint. Split on kind before counting, and compare each provider to the official expectation independently.

Solution. The two official groups report 10 of 10 and 15 of 15. The last two rows report controls. The Lean proof `controlDoesNotInflate` derives the group isolation rule from `stagedAppend`. The executable tests read the reported CSV by kind and confirm the counts. A provider-specific mismatch will appear in its own column even if a superficial report kept only an aggregate. Rerun with the same expected answers and identify the changed source ID before attributing the difference to a provider release.

# Chapter 5 · Design a replication that could disagree

One plausible hypothesis is that a new provider version preserves the same observable results on these inputs. A competing hypothesis is that it updates permitted key encodings or changes context handling. Pin both versions and keep role, OID, corpus selection and all container bytes fixed. Change just one provider, then compare case-level data and classify setup failures separately. A changed result on a previously passing case falsifies the first hypothesis for that release pair. A second batch using the same pinned binaries tests reproducibility of the harness, not portability to different providers.

The published fixture sample is finite and purposefully constructed. Neither matching every sample here nor completing the Lean build implies that all conforming inputs give the same answer. This project shows a reproducible process for observing evidence on selected standardized interfaces. Publish the selection and omissions along with the counts. If a later group uses a prehash scheme or a different parameter set, add it as a separately defined experiment with independently sourced expectations.

# Sources

[NIST FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) defines ML-KEM. [NIST FIPS 204](https://csrc.nist.gov/pubs/fips/204/final) defines ML-DSA. The [public NIST ACVP sample corpus](https://github.com/usnistgov/ACVP-Server) supplies the two groups, pinned to a commit in the data manifest.

[RFC 9935](https://www.rfc-editor.org/rfc/rfc9935.html) describes the ML-KEM object identifiers and private-key container. [RFC 9881](https://www.rfc-editor.org/rfc/rfc9881.html) describes the ML-DSA public-key container. The [OpenSSL 3.5 pkeyutl documentation](https://docs.openssl.org/3.5/man1/openssl-pkeyutl/) specifies the supported operation and context options. The [JDK 25 KEM API](https://docs.oracle.com/en/java/javase/25/docs/api/java.base/javax/crypto/KEM.html) and [Bouncy Castle context API](https://downloads.bouncycastle.org/java/docs/bcprov-jdk18on-javadoc/org/bouncycastle/jcajce/spec/ContextParameterSpec.html) give the Java interface boundary. Primary sources were checked on 1 January 2027.
