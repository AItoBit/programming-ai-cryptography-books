# 47P · Reproducing Post-Quantum Interoperability

[Read online](https://aitobit.github.io/programming-ai-cryptography-books/books/applied-cryptography/47-post-quantum-deployment/47P-reproducing-post-quantum-interoperability/verso/47P.html) · [PDF](pdf/47P.pdf) · [Verso](verso) · [Code](code) · [Data](data) · [Lean](lean)

Curriculum page 51 specifies OpenSSL, Java and Python. Both provider paths matched all ten selected ML-KEM-768 decapsulation answers and fifteen pure external ML-DSA-65 verification answers. Two local controls also passed. [Data manifest](data/manifest.json) · [Raw results](data/results.csv) · [Execution evidence](evidence/test.log)

## Reproduce

Use OpenSSL 3.5.10, CPython 3.12.16, Eclipse Temurin 25.0.5.1+2 and the pinned [Bouncy Castle 1.83 JAR](https://repo.maven.apache.org/maven2/org/bouncycastle/bcprov-jdk18on/1.83/bcprov-jdk18on-1.83.jar). The harness checks the JAR digest before compiling the Java bridge.

```sh
python -B -m unittest discover -s code -v
python -B code/suite.py --jar /absolute/path/to/bcprov-jdk18on-1.83.jar --output repeated.csv
diff -u data/results.csv repeated.csv
(cd lean && lake build)
```

The [Python harness](code/suite.py) constructs the DER wrappers, runs the OpenSSL CLI and builds the [Java provider bridge](code/Provider.java). Java uses SunJCE for ML-KEM and Bouncy Castle for pure ML-DSA. To regenerate the selection from the pinned upstream snapshots, place the prompt and expectedResults JSON files in the named subdirectories and run `python code/pin_vectors.py UPSTREAM data/vectors.jsonl.gz`.

## Proof map

| Lab | Claim and assumptions | Check |
| --- | --- | --- |
| 1 | Both observations must equal the trusted expected answer. Provider agreement alone is insufficient. | [`matchIff`](lean/Conformance.lean#L21), [`agreementIsNotCorrectness`](lean/Conformance.lean#L30), fixture extractor |
| 2 | The limited DER length model uses one, two and three length octets for 127, 128 and 2,400 respectively. | [`derLengthBoundary`](lean/Conformance.lean#L44), Python DER tests |
| 3 | ML-KEM-768 requires 1,088 ciphertext bytes in the tested input contract. | [`truncatedShape`](lean/Conformance.lean#L39), malformed-length and changed-context executions |
| 4 | Explicit case kinds keep extra controls out of the conformance numerator. | [`stagedAppend`](lean/Conformance.lean#L51), [`controlDoesNotInflate`](lean/Conformance.lean#L55), CSV assertions |

Lean proves shape, agreement and accounting rules. Cryptographic computation and provider conformance remain behind the integration test boundary. The published results are counts on a defined corpus, with no timing or certification claim.

## Rebuild the editions

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

Lean 4.19.0 and Verso v4.19.0-patch1 are pinned. [Axiom audit](evidence/lean.log) · [Edition parity](evidence/editions.log)
