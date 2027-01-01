import VersoManual

open Verso.Genre Manual

#doc (Manual) "Verified Wrappers for Cryptographic APIs" =>
%%%
authors := ["AItoBit"]
%%%

48D · Build a Rust receipt that exposes the exact bytes accepted by a standard signature library. Prove the wrapper's data flow in Lean and check the correspondence with executable conformance tests.

# What does a successful call authorize?

Imagine a service that accepts a signed job description. Its verification library returns success on one byte sequence. A downstream function later obtains a byte sequence from a different buffer. The type of the second buffer is the same as the first, so an interface built around a Boolean and two ordinary byte slices has no automatic way to tie the decision to the payload. A stronger boundary returns the checked bytes together with their verification context. The consumer takes its data from that result.

This book develops that boundary for plain Ed25519. It uses Rust 1.85.1, the public strict verification API of ed25519-dalek 2.2.0, and Lean 4.19.0. Familiarity with ownership and algebraic data types will help. The mathematical prerequisite is the meaning of an implication and a case split. Begin with the interface design, then follow one invocation across both the Rust code and the Lean model. The last chapter shows which evidence to review when a dependency or application policy changes.

The deliverable answers a specific claim: when this wrapper issues a receipt, the receipt's message, public key encoding and signature are the ones associated with the accepted verification call. For the abstract model, we prove the exact routing of these data. For the implementation, we inspect the Rust definition, require compile-time restrictions on the public API, and run published vectors against the pinned library. The primitive stays the responsibility of the library. None of the work needs access to a private signing key.

# Chapter 1 · Decide what belongs in the result

A signature check has three inputs. The public key names the verification context. The message is a finite byte sequence, including its length. The signature is the exact signature supplied to the verifier. A successful library call is meaningful only in relation to that tuple. A receipt represents the application-level evidence produced by the wrapper after the call.

The first design decision is to keep exact bytes. A verifier must see the byte sequence supplied by the application, including any encoding decisions already made by its protocol. A consumer may parse those checked bytes afterward. If the protocol canonicalizes structured data, that canonicalization has to be part of an agreed signing and verification convention. Our wrapper does not introduce text normalization, decoding, field reordering, hashing on behalf of the caller, or implicit Ed25519 context variants. The raw message passes to the library unchanged.

The second decision is to keep the configured public key. A signature checked against whatever key accompanies a file offers a different assurance from one checked against a known key from application configuration. The example CLI accepts a trusted key file as its first argument. The caller is responsible for selecting that file from trusted configuration. The Rust code creates a verifier once and the receipt borrows it. Choosing an application principal, protecting its configuration, and rotating trusted keys happen outside this wrapper.

For an application with multiple principals, a receipt from one verifier should be checked against the receiver's expected key. The `bytes_for` method performs that exact comparison on the public key encodings and returns the message only for an equal encoding. A second verifier built from the same key bytes is acceptable. This policy compares identities expressed as byte encodings. It makes no claim about equivalence of different encodings or about a registry's enrollment rules.

## Lab 1 · Preserve a one-byte message

Run the two public RFC 8032 fixtures. The first contains an empty message and the second contains the byte 0x72. Show how to recover the message and signature from the successful second receipt. Explain why the original length and the slice identity are stronger evidence than matching a printed representation.

Hint. Byte 0x72 prints as lowercase r in ASCII. The RFC's message is the decoded byte, not the two ASCII hex characters appearing in the fixture table.

Solution. Decode the fixture fields as bytes and construct a verifier from the 32-byte public key. Verify the one-byte message and the decoded 64-byte signature. The receipt returns the same message and signature slices, and its key getter returns the configured public encoding. The Rust test `official_vectors_bind_original_slice_key_and_signature` compares the slice identities as well as the public key bytes. The CLI returns zero or one as the exact message length for the two official fixtures. In Lean, `acceptsFixture` checks the one-byte case in a toy Boolean backend, and `acceptedBytes` generalizes the provenance claim to any backend.

# Chapter 2 · Design the Rust boundary

The verifier owns its parsed verifying key. It first requires a 32-byte public encoding, delegates decoding to the library, and rejects a library key classified as weak. The method that checks a signature first converts the input signature reference to a reference to a 64-byte array. A length mismatch returns a dedicated error. This conversion checks the shape and borrows the bytes. The signature object passed to the library represents that supplied array.

The next step passes the original message slice to `verify_strict` and propagates a library rejection. The last step constructs a receipt containing the same message reference, the same signature reference and a reference to the configured verifier. There is one constructor site in the module. No mutable reference or arbitrary setter is exposed by this interface. The crate forbids unsafe code in its library module.

The key, message and signature appear in the last expression of the method because it is exactly the point at which proof and implementation should meet. The runtime path is short enough to audit. In the successful branch the message variable sent to the library is the same variable stored in the receipt. The key is the verifier's field before success and after success. The signature object may be copied into the library's fixed-size representation, but the receipt borrows the raw array from which it was made. This is the correspondence argument for the Rust implementation. The Lean model uses immutable finite sequences and establishes a value equality. It does not assert an address identity for a Rust slice.

Two borrow lifetimes describe the dependencies. The key lifetime keeps the issuing verifier available. The data lifetime bounds how long the receipt can borrow the message and signature. Shared references allow access without copying and exclude safe mutation that would overlap a live use of the receipt. They do not deduce anything about trust. A receipt issued from a genuinely different public key remains evidence of a different verification context.

The verification step belongs to ed25519-dalek. The crate's documentation distinguishes key decoding from strict signature verification and explains its encoding rules. This volume uses that exact library operation. The two RFC vectors are positive interoperability checks for ordinary encodings. The observed results are insufficient to certify the library against all encodings or to claim that every other Ed25519 implementation accepts the same set.

## Lab 2 · Locate three rejected programs

Take the API and try three changes. Construct the receipt from a calling module without invoking the verifier. Then try to change the message while a later statement reads through its receipt. Finally, create a verifier inside a function and return its receipt to the caller.

Hint. These are checks of field visibility and borrow scope. The last two programs can fail even when the same application accepts a published signature at runtime.

Solution. Direct construction from outside the module fails because the fields are private. Changing the buffer while the receipt is still used fails because the shared borrow remains live. Returning a receipt tied to a local verifier fails because the key reference would not outlive the use. The three Rust compile-fail examples live in the documentation of `Receipt`. The compiler diagnostics for the intended checks are E0451, E0502 and E0515 respectively. In Lean, `exactIssuance` gives the possible outputs of the issuance function. The Lean structure itself can describe arbitrary records. The theorem applies to records obtained from that function, just as the proof of the Rust API depends on its actual construction boundary.

# Chapter 3 · Prove the claim with an arbitrary backend

Write a backend as a total function from a public encoding, a message and a signature to a Boolean. The total Boolean is an abstraction. The real library operation uses a Result and may return a variety of errors. The wrapper only needs the distinction between continued execution with success and a rejected verification. The model begins with a configuration containing an already accepted public key encoding. It abstracts away parsing that key.

The function `issue` examines signature length first. If the supplied length differs from 64, it returns none. Otherwise it evaluates the backend on the configured key, message and signature. A false result also returns none. If both gates are satisfied, it returns exactly one receipt with the same three fields. This is a complete case split on two Boolean decisions. Neither branch reconstructs a message from independent metadata.

The forward direction of `exactIssuance` follows by ruling out the two none branches. The remaining equality between optional receipts forces equality of their contents. The reverse direction substitutes the stated receipt and Boolean conditions and evaluates the successful branch. `acceptedBytes` projects the tuple equality into three equalities. `conditionalSoundness` takes an additional hypothesis: whenever this chosen backend answers true on a tuple, a relation named checked holds on that tuple. We apply that hypothesis only after the theorem pins down the tuple exactly.

This distinction is useful during review. `exactIssuance` proves wrapper data flow for every Boolean backend, even one that always answers true. `conditionalSoundness` names the extra assurance the application needs from its actual library. That hypothesis is passed explicitly to the theorem. It is neither a new axiom nor a Lean proof of the library. The executable tests link the abstract checks to observed behavior only on their declared inputs.

A consumer that requests bytes for a specific key adds one more condition. `onlyBoundKey` expands the optional result from `bytesFor` into key equality and message equality. The end-to-end theorem `exactDelivery` applies both facts to the issuance result. Any delivered bytes equal the original message, and the accepted backend call also holds under the required key. The proof simply substitutes equal public encodings. It does not claim that the key policy authorizes a business action.

## Lab 3 · Separate the reasons for rejection

Use the second public vector and replace its byte 0x72 with 0x52. Restore the original message and substitute the first vector's public key. Then try an input with a 63-byte signature. For each case, decide which check signals failure. Finally, pass a successful receipt for the second key to an application expecting the first key.

Hint. A failed signature verification and a rejected downstream key policy occur on different sides of the issuance boundary.

Solution. The first two changes are well-shaped inputs but the library rejects the proposed tuples. The short signature fails at the wrapper's length gate. A genuine accepted receipt from the second key still produces no bytes when the consumer calls `bytes_for` with the distinct first key. Rust runs these cases in `mismatched_bytes_and_key_are_rejected` and `malformed_api_inputs_have_no_receipt`. The Lean toy backend checks `editedFixtureRejected`, `wrongKeyFixtureRejected`, `lengthGateFixture` and `policyFixture`. The toy backend is equality-based so the proofs can demonstrate the wrapper paths without pretending to implement Ed25519.

# Chapter 4 · Keep evidence reusable

To rerun the main checks from the volume directory, use the pinned Rust and Lean projects. Cargo's lockfile fixes the library and the resolved transitive dependencies. The fixture file contains public values from RFC 8032, Section 7.1. The integration test reads the fixture table directly and passes bytes to the same public Rust API used by the CLI.

```
(cd code && cargo test --locked --release)
(cd code && cargo build --locked --release)
(cd lean && lake build)
```

The standalone CLI accepts three files: a trusted public key encoding, raw message bytes, and raw signature bytes. It reports the length from the accepted receipt. It emits an explicit failure and a nonzero exit code for rejected inputs. The data directory includes the two fixtures and the tested CLI outcomes. A successful CLI invocation does not create a persisted trusted token. A later caller must verify again or keep a receipt through the in-process API.

Use three kinds of regression checks. Positive vectors detect accidental incompatibility or byte rewriting. Negative runtime tests check that malformed or mismatched inputs do not produce a receipt. Compile-fail examples check that external callers cannot construct a receipt directly, mutate borrowed data during use or outlive its verifier. The proof module is built and audited separately. Its theorems explain model behavior and the exact premises required to transfer a truth claim through a successful issuance.

The wrapper performs a constant-size length check and carries fixed-size references. It does not traverse or copy the message for receipt construction. The cryptographic library still processes the message, and the CLI reads the file into memory. The latter needs space linear in the message length. The proof model uses lists, where length and equality have their own traversal costs. Its implementation is a reasoning aid rather than a claim about Rust cost or constant-time behavior.

The run includes two positive RFC inputs and several targeted negative inputs. It does not sample a distribution of real documents or library versions. A pass count cannot be converted into a probability of catching an interface bug. The chosen cases are diagnostic because each has a distinct expected outcome. Confidence comes from matching negative cases, enforcing the API boundary with the compiler, and proving the model for arbitrary messages and Boolean backend functions. Timing and full conformance across platforms remain outside the experiment.

## Lab 4 · Compose a downstream policy

A service uses two provisioned public keys. A worker receives a successful receipt and must accept payloads only for the configured key of its queue. Design a consumer with that check. Explain what must be added when a queue also requires a freshness condition.

Hint. First derive which key and bytes were observed. Freshness is an independent application predicate over the verified payload and the service state.

Solution. Call `receipt.bytes_for(&queue_verifier)` and only process the returned slice. Never separately fetch another message after this check. The Rust key-policy test covers both the correct and incorrect key. Lean's `exactDelivery` proves the composition of issuance and delivery under its separately stated assumptions. To add freshness, parse the same returned bytes under a specified input schema, validate an agreed freshness field, and keep any state needed for replay policy. Neither the existing wrapper theorem nor its conformance tests attest freshness.

# Chapter 5 · Make the next change falsifiable

Imagine updating the verification library while keeping the wrapper source and tests identical. One hypothesis is that the release changes only internals while preserving every observed admission result. Another is that the library changes which representations its public verification operation accepts. Keep the original dependency lock and a second proposed lock, run the same published standard and library conformance fixtures through each, and compare observable results before deciding whether the wrapper contract needs revision. Rebuild the Lean model separately. If the same model proof compiles and a known fixture changes admission, the difference locates a change in the implementation boundary rather than a failure of the data-flow proof.

A second experiment concerns API design. Add an owned receipt that takes ownership of the original message instead of borrowing it. Compare caller ergonomics and allocation counts for end-to-end requests with and without that design, while verifying the same unchanged byte slice. State where ownership moves and which implementation, if any, copies a payload. The hypothesis that ownership avoids an extra copy is refuted by an observed extra allocation of equivalent size on the measured path. This book supplies the borrowed baseline and its exact-value contract. It reports no allocation experiment for the alternative.

A review record should point to a dependency lock, the source of each fixture, the verified bytes' ownership path and the exact theorem used to justify each guarantee. Ask whether a caller could supply a different key, whether a separate copy or parser changed the byte sequence, and whether the claimed property originates in the model or the backend documentation. That review remains useful even if the library has no visible behavior change on the fixtures.

# Sources

[IETF RFC 8032](https://www.rfc-editor.org/rfc/rfc8032), Sections 5.1 and 7.1, defines plain Ed25519 and the public conformance values used here. The [ed25519-dalek 2.2.0 verifying-key interface](https://docs.rs/ed25519-dalek/2.2.0/ed25519_dalek/struct.VerifyingKey.html) documents from_bytes, is_weak, as_bytes and verify_strict.

The [Rust reference on visibility and privacy](https://doc.rust-lang.org/reference/visibility-and-privacy.html) specifies the field visibility boundary. [The Rust book's borrowing chapter](https://doc.rust-lang.org/book/ch04-02-references-and-borrowing.html) explains shared and mutable references. The [Lean language reference on proof validation](https://lean-lang.org/doc/reference/latest/ValidatingProofs/) describes the role of the kernel and the axiom audit. Primary references were checked on 1 January 2027. The exact toolchain, dependency and test evidence accompany the source.
