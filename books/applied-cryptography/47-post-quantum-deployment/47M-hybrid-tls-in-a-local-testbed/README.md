# 47M · Hybrid TLS in a Local Testbed

A reproducible interoperability lab for RFC 10024. Go and OpenSSL negotiate X25519MLKEM768 and a classical X25519 baseline over IPv4 loopback. The test records negotiated groups, certificate outcomes, stream-byte counts and elapsed handshake time. It also tests both directions of interoperability.

[Read online](https://aitobit.github.io/programming-ai-cryptography-books/books/applied-cryptography/47-post-quantum-deployment/47M-hybrid-tls-in-a-local-testbed/verso/47M.html) · [PDF](pdf/47M.pdf) · [Verso](verso) · [Code](code) · [Lean](lean) · [Data](data)

The volume follows page 51 of the curriculum and the matching entry in `languages.json`. The required components are OpenSSL, Go and Python. Lean 4 is an additional model of the acceptance policy and measurement arithmetic.

| Component | Version used | Source and entry point |
| --- | --- | --- |
| OpenSSL TLS endpoint and temporary certificate fixture | OpenSSL 3.5.10, default provider | [Loopback harness](code/lab.py), [client verification reports](data/openssl-client.txt) |
| Second implementation and stream observation | Go 1.26.0 on Linux amd64, standard library only | [Probe](code/main.go), [Go tests](code/main_test.go) |
| Experiment control, analysis and repeatability tests | CPython 3.12.16, standard library only | [Experiment](code/lab.py), [Python tests](code/test_lab.py) |
| Formal acceptance and arithmetic | Lean 4.19.0 | [Model](lean/Handshake.lean), [audit](evidence/lean.log) |
| Rebuildable publication | Verso v4.19.0-patch1, ReportLab 4.4.10 and lxml 6.1.1 | [Locked Verso project](verso/lake-manifest.json), [PDF rendering](pdf/build.py) |

## Run the experiment

Use a Linux system with the versions above and the OpenSSL and Go binaries on the path. From this directory:

```sh
scratch=$(mktemp -d)
(cd code && go test ./... && go build -buildvcs=false -o "$scratch/probe" .)
python -B code/lab.py --client "$scratch/probe" --out "$scratch/results" --pairs 30
python -B -m unittest discover -s code -v
(cd lean && lake build)
```

The harness creates two disposable certificate roots, tests one intended server identity, and releases its loopback sockets and temporary files. The timed direction is Go client to OpenSSL server. The OpenSSL client to Go server probes independently verify the same hybrid and classical groups. Neither probe depends on an external server or public trust store.

## Evidence

- [Primary raw pairs](data/paired.csv), [summary](data/summary.json) and [environment](data/environment.json).
- [Negative controls](data/negative.csv), [reverse-role Go observations](data/reverse.csv) and [reverse-role OpenSSL report](data/openssl-client.txt).
- [Independent second batch on the same host](data/replication), [run receipt](evidence/run.log) and [edition receipt](evidence/editions.log).

Both batches completed 30 fresh pairs after five warm-ups per group. All accepted hybrid cases negotiated group 4588. Each batch rejected a wrong hostname, an unrelated root and incompatible singleton group settings. In the primary batch the hybrid increased the Go client's median writes by 1,184 bytes and median reads by 1,088 bytes. The paired median handshake-time difference was 0.161 ms in the first batch and 0.192 ms in the repeat. Byte counts are returned TCP-stream bytes inside the TLS handshake call. They exclude packet overhead, dial, close and process startup. The two runs used the same host and do not estimate deployment latency.

## Map from claims to checks

| Claim | Lean declaration | Hypotheses and correspondence |
| --- | --- | --- |
| Lab 1, distinct group IDs and common support | [`registryDistinct`](lean/Handshake.lean#L23), [`commonMember`](lean/Handshake.lean#L17) | RFC 10024 and RFC 8446 identifiers. Membership describes the two supplied lists. The Go and OpenSSL receipts identify the real negotiated group. |
| Lab 2, independent authentication requirements | [`acceptanceCriteria`](lean/Handshake.lean#L36), [`noHostname`](lean/Handshake.lean#L41), [`untrustedRoot`](lean/Handshake.lean#L44), [`noFallback`](lean/Handshake.lean#L47), [`rejectResumption`](lean/Handshake.lean#L50) | The policy consumes a truthful observation record. The actual certificate checks come from OpenSSL and Go. |
| Incompatible singleton policies | [`singletonIncompatible`](lean/Handshake.lean#L21) | The client and server accept exactly one different group each. The integration test records the actual refusal. |
| Lab 3, share costs and partial I/O | [`shareOverhead`](lean/Handshake.lean#L61), [`bytePartition`](lean/Handshake.lean#L69), [`shortIoFixture`](lean/Handshake.lean#L78) | Payload lengths from the standards, and returned byte counts rather than buffer sizes. The Go test verifies the wrapper with partial operations. |
| Lab 4, paired statistic and additive block delay | [`pairedFixture`](lean/Handshake.lean#L95), [`noSharedOffset`](lean/Handshake.lean#L82), [`swapPair`](lean/Handshake.lean#L87) | Exact integer arithmetic on one worked fixture. The Python implementation computes the measured median and bootstrap separately. |

Lean checks the observation policy and arithmetic. The TLS handshake, certificate verification, record processing and network measurements retain their own integration tests and receipts. The four exercises include Python, Go or OpenSSL checks according to the part they exercise, with Lean declarations for the mathematical parts.

## Rebuild the editions

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The parity check uses Poppler's `pdfinfo` and `pdftotext`. The bibliography links to RFC 8446, RFC 10024, FIPS 203 and the official OpenSSL and Go documentation.
