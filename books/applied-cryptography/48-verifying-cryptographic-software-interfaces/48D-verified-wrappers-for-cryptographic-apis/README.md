# 48D · Verified Wrappers for Cryptographic APIs

An English laboratory on preserving the exact message, signature and configured key across a verification API. The Rust wrapper calls an established Ed25519 library. Lean proves the wrapper's abstract data flow and names explicitly the backend premise needed to infer an additional verification relation.

[Read online](https://aitobit.github.io/programming-ai-cryptography-books/books/applied-cryptography/48-verifying-cryptographic-software-interfaces/48D-verified-wrappers-for-cryptographic-apis/verso/48D.html) · [PDF](pdf/48D.pdf) · [Verso](verso) · [Rust](code) · [Lean 4](lean) · [Data](data)

The project follows curriculum page 52 and its entry in `languages.json`. Both required languages are used.

| Component | Tested version | Entry point |
| --- | --- | --- |
| Wrapper, executable probe and integration tests | Rust and Cargo 1.85.1, ed25519-dalek 2.2.0 on Linux x86-64 | [Library and API doctests](code/src/lib.rs), [CLI](code/src/main.rs), [integration tests](code/tests/conformance.rs), [dependency lock](code/Cargo.lock) |
| Boolean-backend model and proofs | Lean 4.19.0 | [Proof module](lean/ReceiptProof.lean), [axiom audit](evidence/lean.log) |
| Rendered editions | Verso v4.19.0-patch1, ReportLab 4.4.10 and lxml 6.1.1 | [Manuscript](verso/Book.lean), [Verso manifest](verso/lake-manifest.json), [PDF build](pdf/build.py) |

## Reproduce

From the volume root:

```sh
(cd code && cargo test --locked --release)
(cd code && cargo build --locked --release)
(cd lean && lake build)
```

The test files include the complete exercise checks. The Rust test executes the CLI with two public vectors and four rejection cases. The CLI's three arguments are files containing the binary public key from trusted configuration, message bytes, and a binary signature. The published fixture table is [RFC 8032 Section 7.1's first two vectors](data/rfc8032.tsv), with the public verification inputs only. Its second message is one byte, 0x72. Direct outcomes for the six cases are in [cli-results.json](data/cli-results.json). [The Rust receipt](evidence/rust.log) records the test execution and the three exact compile-fail diagnostic codes.

## Claims and assumptions

| Claim | Proof declaration and relevant executable check | Boundary |
| --- | --- | --- |
| Issuance binds the original inputs | [`exactIssuance`](lean/ReceiptProof.lean#L27), [`acceptedBytes`](lean/ReceiptProof.lean#L44) and `official_vectors_bind_original_slice_key_and_signature`. | The backend receives the key, byte sequence and signature specified by the issuance function. Rust's tests also compare slice identities. |
| Length or library rejection yields no receipt | [`malformedReject`](lean/ReceiptProof.lean#L36), [`backendReject`](lean/ReceiptProof.lean#L40), [`lengthGateFixture`](lean/ReceiptProof.lean#L100), [`editedFixtureRejected`](lean/ReceiptProof.lean#L94), [`wrongKeyFixtureRejected`](lean/ReceiptProof.lean#L97) and `malformed_api_inputs_have_no_receipt`. | Length 64 is the wrapper gate. Signature acceptance is delegated to the selected library operation. |
| Library evidence transfers to the returned tuple | [`conditionalSoundness`](lean/ReceiptProof.lean#L54). | Requires [`RelationContract`](lean/ReceiptProof.lean#L51) for the selected backend and relation. |
| A caller cannot manufacture or change the receipt data through ordinary safe API use | [`exactIssuance`](lean/ReceiptProof.lean#L27) describes the output of the Lean issuance function. Rust's compiler diagnostics E0451, E0502 and E0515 test constructor privacy and the two borrow obligations. | The Lean theorem covers the model's issuance function. The compiler cases concern the actual Rust API. |
| Downstream consumers get only the original message bound to their required key | [`onlyBoundKey`](lean/ReceiptProof.lean#L61), [`rejectDifferentKey`](lean/ReceiptProof.lean#L67), [`exactDelivery`](lean/ReceiptProof.lean#L71), [`policyFixture`](lean/ReceiptProof.lean#L103) and `mismatched_bytes_and_key_are_rejected`. | The configured key is chosen by the application. Identity equality is equality of serialized public key encodings. |

The proof module has no new axioms or admitted declarations. Its audit reports the standard Lean axiom `propext`. Executable evidence establishes the observed fixture cases and compiler checks. The provenance argument maps the actual Rust constructor to the model by inspection. No machine-checked refinement of the Rust compiler or the cryptographic library is claimed. The model and experiment concern data flow, policy and conformance evidence.

## Rebuild PDF and HTML

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The parity checker uses Poppler's `pdftotext` and `pdfinfo`. The exact bibliography links, edition parity and publication artifact hashes are recorded in [editions.log](evidence/editions.log).
