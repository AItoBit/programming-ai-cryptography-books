import VersoManual

open Verso.Genre Manual

#doc (Manual) "Sign and Verify a Trained Model" =>
%%%
authors := ["AItoBit"]
%%%

45U · A hands-on introduction to exact-byte model releases. Train a two-feature model, ship it as JSON, and use an independently selected public key to check what was signed before the reader interprets it. No prior cryptography or machine learning is required.

# Begin with a model small enough to audit

A colleague sends you a model that turns two sensor bits into a decision. The file looks plausible, but your program needs a way to recognize the file that the expected publisher actually prepared. The publisher can sign the file with a private key. A reader who already knows the corresponding public key can ask an established implementation whether a detached signature verifies for those exact bytes. After this check, the reader still needs to decide whether those bytes describe a model it can load.

We use a model with two integer weights and a bias. Multiply each input by its weight and add the bias. Predict +1 when the score is nonnegative, and -1 otherwise. The bias makes it possible to predict -1 at the origin. Training begins at zero. Read each labeled row in order and predict. When the prediction differs from the label, add the label times each input to the corresponding weight and add the label to the bias. A full pass is called an epoch. The same four rows are used in each of four epochs. There is no shuffling, floating-point rounding or external dataset.

```
x1,x2,label
0,0,-1
0,1,1
1,0,1
1,1,1
```

## Exercise 1 · Recover the model by hand

Starting from zero, write down the weights and bias after each pass. Identify a row for which the trained score is zero. Explain what preserves the final parameters if we keep processing these rows in the same order.

Solution. In the first pass, the origin is initially a mistake, so only the bias changes, to -1. The next row is also a mistake, so the second weight becomes 1 and the bias returns to zero. The remaining scores are zero or positive and their labels are +1. In the second pass the origin again lowers the bias to -1. The row (0, 1) scores zero and is accepted. Row (1, 0) raises the first weight to 1 and returns the bias to zero. In the third pass only the origin changes the model. By the fourth pass all four rows agree with the model.

```
epoch          0          1          2          3          4
(w1,w2,b)  (0,0,0)    (0,1,0)    (1,1,0)    (1,1,-1)   (1,1,-1)
final score at (0,1): 0
final predictions in CSV order: -1, +1, +1, +1
```

The Python solution is `training_trace` in `code/exercises.py`. Lean computes the same trace and predictions in `exercise1_trace` and `exercise1_predictions`. For any fixed list whose predictions already agree with its labels, `epoch_fixed` proves that a pass leaves the model unchanged. It makes no promise that all training sets reach this condition.

# Package the trained parameters

A release consists of a byte string and a detached signature. In this project the byte string is the exact content of `model.json`, including its one trailing newline. The producer sorts keys and uses compact JSON so a reader can rebuild the same toy file. The verifier works on the received bytes directly. It can accept a differently formatted model when that different file carries its own valid signature and meets the same schema.

```
{"bias":-1,"schema":"aitobit.linear-binary.v1","weights":[1,1]}
```

The three members identify the schema version and hold the parameters. A supported version means the reader knows what that pair of weights and the bias mean. Both weights and the bias must be integers from -1,000,000 through 1,000,000, inclusive. The gate accepts exactly two weights and exactly the three named members. These limits define this tutorial format. Python uses arbitrary-precision integers and the schema bound also makes the artifact easy to port to other languages.

The publisher generates a disposable Ed25519 signing key via the Python `cryptography` API. It signs the bytes once and keeps the raw 64-byte signature separately. The raw 32-byte public key can be provided to a reader. In this reproducible demo the key distributed with the teaching fixture is a trust reference for a local experiment. A real reader needs a trusted distribution channel or a pinned public key selected independently of the artifact and signature. A key taken from the same untrusted download cannot establish the publisher's identity.

# Authenticate first and interpret second

The sample command takes three paths. It reads them in binary mode and bounds each read. For the model the limit is 4096 bytes. The signature and key also have exact size checks. The program calls the library with the trusted key, the detached signature and the byte string in memory. A refusal ends the operation. A successful call allows the identical immutable byte string to flow to the parser. Reopening the pathname after verification could read a different file. Parsing and serializing before verification could transform the very evidence you intend to check.

```
read bounded bytes             -> enforce envelope sizes
verify with chosen public key  -> stop if the library rejects
decode the same bytes as UTF-8 -> parse and validate schema
return parameters             -> evaluate the integer model
```

The Lean gate exposes this contract in `accepted_exact_inputs`. Acceptance implies that the envelope passed, that the verifier returned true for the same key, signature and bytes, and that the decoder returned that model for those same bytes. The theorem is parameterized over the two components, so its conclusion is about application control flow. The actual verifier is `cryptography`, tested here using a known answer from RFC 8032 and the attached model release.

## Exercise 2 · Change one byte while preserving JSON meaning

Replace the final line feed with one ASCII space. Compare the two byte strings and what the schema parser would return for each. Then run the changed bytes through the gate with the original signature. Which step refuses the release?

Solution. Both characters are valid trailing whitespace. The parsed model remains the same. Ed25519 verification is over the serialized bytes, and the experiment returns a signature error before decoding. `newline_mutation` in the Python solutions runs both sides. A second test changes a weight and instruments the parser to confirm it is never called on that rejected candidate. Lean's `exercise2_mutation` proves the branch result for every decoder when the size check passes and the verifier rejects the changed bytes. The known-answer and mutation tests supply concrete observations. The theorem takes the verifier outcome as a hypothesis.

## Exercise 3 · Sign a model that still fails validation

Change the bias to the JSON Boolean `true` and sign the result using the expected key. Check the signature through the library, then try to load the model through the gate. Explain the difference between the outcomes.

Solution. The library accepts this signed byte string. The gate rejects the schema. Python considers `bool` a subclass of `int`, so a generic instance check would accept the Boolean. The validator explicitly checks the integer type and the coefficient bounds. The tested `signed_wrong_schema` solution records the two decisions. Lean's `boolean_bias_rejected` proves that the normalized fields carrying this Boolean cannot yield parameters. Given true verification and that normalized decoder outcome, `exercise3_signed_bad_schema` proves that the gate refuses the release at the schema step.

The parser also rejects duplicate member names, invalid UTF-8, floats, non-finite constants, unexpected keys, incompatible versions and an incorrect weight count. RFC 8259 describes JSON interoperability issues with duplicate names, and the Python parser exposes the member pairs before they become a dictionary. The supplied object hook refuses a duplicate at that point. A limited fixture suite checks malformed bytes, numeric boundary values and representation errors. Lean models the typed field validation, including the two-weight check and coefficient bounds. Python tests cover the mapping from raw UTF-8 to those typed fields.

## Exercise 4 · Choose the trust reference before reading

Generate a second disposable key. Keep the signed model and original signature fixed. Try the public key corresponding to the original signer and then the unrelated public key. State what the outcomes say about the expected publisher and what the model can predict.

Solution. `independent_keys` loads the original model with the expected public key and sees the library reject the unrelated one. Lean's `exercise4_key_policy` combines the two observed verifier outcomes with the size and parsing assumptions and gives exactly those gate decisions. In a real distribution the trust reference ties the key to a publisher under an external policy. The signature check says which bytes that key authorized. A separate model evaluation answers how often its predictions are correct on appropriate data.

# Run the release and read the evidence

The teaching fixture contains the model JSON, the detached signature and the demonstration public key. The signing key was generated in memory and was never written into the fixture. Training again gives identical model bytes under the specified producer. A fresh signing key gives a fresh bundle. Run these commands in the volume directory.

```
python -m pip install -r requirements.txt
python code/model_release.py demo
python code/model_release.py verify data/model.json \
  data/model.ed25519 data/demo-public-key.ed25519
python code/exercises.py
python -m unittest discover -s code -v
(cd lean && lake build)
```

On the pinned run, Python reported the final weights (1, 1), bias -1 and the four predictions -1, +1, +1, +1. All ten Python tests passed. The RFC 8032 test reproduces the public key and detached signature from Section 7.1, Test 1, and verifies its empty payload through the library. As expected, the empty payload fails the model schema after successful verification. The exercise fixture also verifies in a separate OpenSSL CLI invocation. The data are deliberately small. These observations cover the packaged release and the recorded cases. A deployment may also need key rotation, expiry, replay policy, model evaluation and safe resource limits. Those are separate policies beyond this fixture.

The associated Lean project uses only Lean's core distribution. `Audit.lean` prints the dependencies of the definitions and claims. The Python implementation and formal model share a training recurrence, predictions, typed schema checks, size checks and gate branch contracts. The Python and Lean traces agree exactly on the supplied training data. The Lean development does not prove correctness of CPython's JSON parser, the Python interpreter or the Ed25519 provider. It also does not formalize publisher identity or infer security properties from runtime test success.

# References and source map

[Ed25519 API, cryptography 50.0.0](https://cryptography.io/en/50.0.0/hazmat/primitives/asymmetric/ed25519/) documents key generation, serialization, signing and verification failure. [RFC 8032, Section 7.1](https://www.rfc-editor.org/rfc/rfc8032.html#section-7.1) supplies the interoperability test. [RFC 8259](https://www.rfc-editor.org/rfc/rfc8259.html) specifies JSON syntax and discusses interoperable object member names. [Python 3.12 JSON documentation](https://docs.python.org/3.12/library/json.html) documents object hooks and the defaults used to design explicit schema checks.

The [volume directory](https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45U-sign-and-verify-a-trained-model) contains the executable solutions, test fixture, commands, and a map from each claim to its Lean declaration and verification evidence.
