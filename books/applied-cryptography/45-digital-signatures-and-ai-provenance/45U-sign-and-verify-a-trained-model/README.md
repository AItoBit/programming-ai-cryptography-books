# 45U · Sign and Verify a Trained Model

Train an integer perceptron on four labeled rows. Sign its exact JSON encoding with a disposable Ed25519 key. Load the model only after detached signature verification and a separate schema check.

- [Read online](https://aitobit.github.io/programming-ai-cryptography-books/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45U-sign-and-verify-a-trained-model/verso/45U.html)
- [PDF](pdf/45U.pdf) · [Verso project](verso) · [Code and exercise solutions](code) · [Lean 4 project](lean) · [Fixture](data) · [Recorded checks](evidence)

## Curriculum and implementation

Page 49 of *Programming_AI_Cryptography_2026(1).pdf* specifies the exact JSON, disposable key, verification-before-parsing, changed-byte rejection and independent schema check. Its stack matches the 45U entry in the repository's `languages.json`: Python, `cryptography` and Ed25519. Lean 4 is the accompanying formalization. OpenSSL's CLI is an additional interoperability check; it is not required by the model loader.

| Component | Version tested | Files |
| --- | --- | --- |
| Python | CPython 3.12.16 | [Code](code), [data](data), [pinned dependencies](requirements.txt) |
| `cryptography` / Ed25519 | 50.0.0 with its OpenSSL 4.0.1 provider | [Library integration](code/model_release.py), [known-answer test and schema tests](code/test_model_release.py) |
| Lean 4 | 4.19.0, commit `6caaee842e94`, core distribution | [Model and proofs](lean/ModelRelease.lean), [axiom audit](lean/Audit.lean) |
| Verso | 4.19.0-patch1, commit `1cd32e2f2a8d4bf66b53ded8f61ff33916553f0c` | [Book](verso/Book.lean), [main](verso/Main.lean), [lockfile](verso/lake-manifest.json) |
| PDF and text parity | ReportLab 4.4.10, lxml 6.1.1, Poppler 26.05.0 | [PDF builder](pdf/build.py), [format checker](pdf/check_formats.py) |
| OpenSSL interoperability | System CLI 3.5.10 | [Independent CLI check](code/check_openssl.py) |

## Reproduce the release and the proofs

Run from this directory. The public key fixture is for this teaching example. Supply the public key from your own trust configuration when using the verification CLI for a different model.

```sh
python -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt
python code/model_release.py demo
python code/model_release.py verify data/model.json data/model.ed25519 data/demo-public-key.ed25519
python code/exercises.py
python -m unittest discover -s code -v
python code/check_openssl.py
(cd lean && lake build)
```

`data/training.csv` is the full synthetic training set. `data/model.json` is its deterministic encoding. `data/model.ed25519` and `data/demo-public-key.ed25519` are raw binary files made in one run with a fresh in-memory signing key. The fixture contains neither the signing key nor real training records. The Section 7.1 seed in the RFC test is a public test vector.

## Rebuild the editions

From this directory with the pinned Lean toolchain and Poppler installed:

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

Verso emits the web edition and the document tree consumed by the PDF renderer from the same elaborated source. The checker compares all source headings and body blocks against both formats and checks the internal web targets. The recorded build used the pinned sources in a local dependency checkout.

## Results and scope

| Claim | Lean declarations and hypotheses | Executable evidence |
| --- | --- | --- |
| Exercise 1. Train the four rows and classify them | `exercise1_trace` and `exercise1_predictions` compute the named rows. `tie_at_zero` assumes score zero. `epoch_fixed` assumes every row is already classified correctly. | `training_trace`, `test_training_and_tie`. Trace ends at weights (1, 1), bias -1. |
| Exercise 2. A rejected candidate cannot become a model | `exercise2_mutation` assumes the changed payload passes size and the verifier returns false for those bytes. `accepted_exact_inputs` identifies the exact inputs used on acceptance. | `newline_mutation` preserves the parsed model and fails verification. A changed-weight test checks that parsing did not run. |
| Exercise 3. Signed content must still satisfy the schema | `boolean_bias_rejected` checks the stated fields. `exercise3_signed_bad_schema` assumes a valid envelope, successful verification and this decoder outcome. `accepted_coefficient_bounds` and `two_weights_required` verify the typed bounds and arity. | `signed_wrong_schema`, `test_schema_matrix`. The library verifies the signed Boolean example and the loader refuses it. |
| Exercise 4. Select the expected key independently | `exercise4_key_policy` assumes the verifier accepts for the expected key, rejects for the other key, and the sizes and parsed model are valid. | `independent_keys` tests both decisions using a fixed signed payload and two corresponding public keys. |
| Oversized input is refused | `size_failure` assumes that `preflight` is false. | `test_preflight_limits` checks envelope lengths and the 4096-byte boundary. |
| Interoperability for the printed vector and model fixture | The gate treats signature validation as an explicit input from the provider. | The RFC 8032 Section 7.1 known answer passes. The system OpenSSL CLI also verifies the supplied bundle. |

The authoring project is complete for the scoped teaching release. Python performs raw UTF-8 parsing, duplicate handling, exact-byte I/O and the library calls. Lean formalizes the recurrence, normalized field validation and the gate. Tests check the data-level correspondence; a verified Python runtime, JSON parser, Ed25519 implementation and key-distribution policy are outside the formalization. No hardware-dependent measurements were needed.

## Primary references

- [RFC 8032, Section 7.1](https://www.rfc-editor.org/rfc/rfc8032.html#section-7.1)
- [RFC 8259, JSON](https://www.rfc-editor.org/rfc/rfc8259.html)
- [cryptography 50.0.0 Ed25519 API](https://cryptography.io/en/50.0.0/hazmat/primitives/asymmetric/ed25519/)
- [Python 3.12 JSON library](https://docs.python.org/3.12/library/json.html)
