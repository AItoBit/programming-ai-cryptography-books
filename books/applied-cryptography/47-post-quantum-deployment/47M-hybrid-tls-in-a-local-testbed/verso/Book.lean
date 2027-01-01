import VersoManual

open Verso.Genre Manual

#doc (Manual) "Hybrid TLS in a Local Testbed" =>
%%%
authors := ["AItoBit"]
%%%

47M · Negotiate a named hybrid TLS 1.3 group between Go and OpenSSL on loopback, test certificate validation independently, and measure the bytes and elapsed time of a fresh handshake.

# What would count as evidence?

A connection that completed provides evidence only about the settings and identities actually used. If an operator intends to deploy a particular key-agreement group, a generic success message leaves an important question unanswered: did the peer use that group? The certificate presents a second question: did the client validate the intended identity through the intended trust anchor? This book builds a test in which each question has an observable answer, then uses the same controlled setup to measure cost.

You will need basic networking, enough Go to read a small program, and enough Python to inspect CSV data and run commands. The testbed needs OpenSSL with TLS 1.3 support for X25519MLKEM768, Go with an API that reports the negotiated group, and Python 3.12. Lean is used to check the finite policy, the arithmetic and the exercises. Work in order through the three configuration checks first. Interpret the stopwatch only after the correctness gates have passed.

The essential experiment uses two independently maintained TLS implementations. OpenSSL acts as server for the paired benchmark. Go acts as client, reads the negotiated group from its connection state, and verifies the certificate. We then reverse the roles and obtain the OpenSSL client's independent report. All connections use IPv4 loopback. Session tickets and resumption are excluded. The observable result comprises the group, protocol, trust decision, bytes and local handshake duration. The experiment tests interoperability for these builds and configurations.

# Chapter 1 · Read the handshake as a set of decisions

TLS 1.3 separates three choices that everyday descriptions often compress into one. A TLS cipher suite selects the authenticated-encryption and key-derivation hash algorithms. A named group specifies a key-agreement mechanism. The certificate chain and signature establish the server identity according to the client's trust rules. In both of our transport configurations, the cipher suite is TLS_AES_128_GCM_SHA256 and the server certificate uses ECDSA over P-256. The choice we vary is the named group.

A fresh connection starts with an offer from the client. TLS 1.3 carries supported groups and key shares in extensions. The peer's response identifies the selected group, and both libraries consume their respective key-agreement contributions as specified by the protocol. The TLS implementation validates the handshake messages and completes authentication and key confirmation. Our application records the resulting group identifier after asking the library to complete the handshake. It does not decode captured protocol messages or access the derived traffic secrets.

RFC 10024 assigns 4588, hexadecimal 0x11EC, to X25519MLKEM768. The other end of our comparison uses X25519, identifier 29. The hybrid uses the standardized ML-KEM-768 and X25519 components exposed through the TLS library. The software here selects the registered group through the public OpenSSL interface and Go's crypto/tls package. It never calculates or assembles key shares. Section 4 of RFC 10024 supplies the lengths used in the cost model later in the book.

A connection with group 4588 and a classical certificate is still useful evidence about hybrid key agreement. It provides no evidence that the certificate was signed with a post-quantum signature scheme. The report therefore keeps key agreement and authentication as separate fields. It likewise distinguishes a version number such as TLS 1.3 from a group or a cipher suite.

## Lab 1 · Observe the selected group in both directions

Run the supplied loopback harness and locate the names and identifiers in the forward and reverse records. Which direction supplies an OpenSSL client identity check? Can a report that mentions AES distinguish the two groups?

Hint. Compare the group and suite columns, then open the OpenSSL client receipt.

Solution. In the timed direction Go reports 4588 for X25519MLKEM768 and 29 for X25519. The OpenSSL server was pinned to exactly the corresponding group. In the reverse direction both the Go server observation and the OpenSSL client report name the expected group, and the OpenSSL client separately reports successful verification of localhost. Both runs use the same AES suite, so that value alone cannot tell the groups apart. The executable checks are in `test_registry_and_openssl_observation` and the Go test `TestGroupsAndCertificateErrors`. Lean's `registryDistinct` checks the two distinct identifiers.

# Chapter 2 · Set up a trust decision you can test

A test certificate is meaningful when its scope and trust are controlled. The harness creates a short-lived private certificate authority in a temporary directory. It gives that authority permission to sign certificates and produces a server leaf with the DNS subject alternative name localhost. The leaf allows the server authentication purpose. The client loads only the intended authority into its trust pool and checks the DNS name localhost. The numeric endpoint remains 127.0.0.1. Routing to an address and verifying a DNS name are different operations.

OpenSSL's client needs explicit certificate verification settings for this experiment. The reverse trace uses an explicit verification CA file, disables default CA sources, requests the hostname check, and requests a fatal error on verification failure. The relevant portion of the command is shown here. The Python harness supplies the port published by the ephemeral Go server.

```
openssl s_client -connect "127.0.0.1:$port" -tls1_3 \
  -groups X25519MLKEM768 -ciphersuites TLS_AES_128_GCM_SHA256 \
  -servername localhost -verify_hostname localhost \
  -verifyCAfile root.pem -no-CAfile -no-CApath -no-CAstore \
  -verify_return_error -brief -no_ign_eof
```

This is an inference about verified connections inside this trust model. A trusted local root, its authorized leaf and a name check are enough to demonstrate our test relationship. They are not a public PKI. The harness creates a second, unrelated root for a trust-failure control and removes all its temporary files once the runs finish. Private keys, key logs and TLS records are never recorded in the release. The data contain version banners, public observations and synthetic certificate diagnostics.

The Go client uses ServerName for the expected certificate identity and an explicit nonempty RootCAs pool. It leaves standard verification enabled. In its connection state a successful verification populates VerifiedChains. The reverse Go server does not request client authentication. Its own verified-chain count is therefore not the reverse-direction server identity verdict. That verdict is obtained from the OpenSSL client report, which must say both that verification passed and that the verified peername was localhost.

## Lab 2 · Separate group evidence from authentication

Predict the result of three controls. Keep the hybrid client and server group but change the expected DNS name to wrong.example. Restore the name and load the unrelated CA. Finally, restore the trust settings and pin the client to classical X25519 while the server permits only the hybrid group.

Hint. The first two controls can reach a handshake state in which the negotiated group is known. That state need not have an authenticated session.

Solution. The first connection fails with a hostname error and the second with an unknown authority error. In the recorded run both still report group 4588, with no verified chains and a failed handshake result. The third has no common group and reports a handshake failure, which the OpenSSL server also records as no suitable key share. The table `negative.csv` contains each classification. The Python tests assert that all three outcomes fail closed. The Go tests check the typed certificate-error classification. `noHostname` and `untrustedRoot` show why the corresponding independent checks are necessary in the Lean acceptance model.

# Chapter 3 · Say exactly what the policy proves

The math model starts at the observation boundary. A group appears in a mutual capability list precisely when it belongs to both lists. This small property matters because a successful connection with an allowed fallback would otherwise be mistaken for one that proves hybrid interoperability. For fixed singleton lists, the two unequal choices have empty intersection. We use the actual library to perform negotiation. The list model explains the acceptance policy without prescribing the peer's preference order when there is more than one common group.

Our hybrid acceptance predicate is a conjunction of six observations. It requires handshake success, TLS 1.3, a valid chain, a matching hostname, the hybrid group, and a fresh session. Lean's `acceptanceCriteria` exposes that exact conjunction. Changing any required fact changes the result. In particular, a successful classical connection is a valid experiment baseline and still fails the hybrid predicate. The Go client logs the outcome of the library's combined certificate verification. The Python harness checks the version, negotiated group, freshness, cipher suite, certificate chain evidence and nonempty transport measurements. Those extra campaign checks enforce the chosen comparison protocol.

In Lean, the evidence fields represent propositions about observations. The proof states what follows if they have been collected faithfully. It does not establish that the TLS implementations conform for every input or that the underlying algorithms are secure. The actual TLS handshakes supply interoperability evidence in both role directions. The negative controls test that the harness and the configured libraries reject the cases they were meant to reject. The model and those runs answer related questions at different levels.

A useful failure report says which boundary was crossed. An unrecognized group string is a configuration input error and is rejected before making a Go connection. An expected hostname or trust rejection is a real handshake attempt. A failure to bind a loopback port or a subprocess timeout invalidates the run. The harness does not count infrastructure failures as successfully rejected certificates. It also refuses to produce an aggregate from duplicate or incomplete pairs.

# Chapter 4 · Count bytes where the program can observe them

The transport counter wraps the Go TCP connection. On each Read and Write, it adds the number of bytes the operation returns. The number of bytes requested by the caller is not the number actually transferred by that call. Error and byte count can be returned together. A partial read of three bytes alongside EOF contributes three. The mock Go transport in `TestByteAccounting` supplies exactly such a case and verifies that error handling preserves the count.

The counters are sampled immediately after the blocking TLS Handshake call. They therefore cover the TCP stream bytes read and written by Go during that call, including TLS records and handshake authentication material. They exclude TCP setup, packet headers and retransmissions, which do not appear as duplicate stream bytes to Go. The sample also precedes the close notification. Process creation, certificate generation and the application conversation lie outside the window. No early application data are sent.

To check whether the size change makes sense, compare the key shares before comparing entire handshakes. RFC 10024 specifies 1,216 bytes for the hybrid client's share and 1,120 for the server's share. The classical X25519 shares each occupy 32 bytes. Their payload differences are 1,184 and 1,088 bytes, a combined difference of 2,272. Client and server headers and certificate signatures remain part of the measured stream. The certificate chain is held fixed within a batch, while the ECDSA signature used during each handshake can have a different DER length. Small variations in received totals are consistent with this explanation. We did not parse individual records to assign the variation to one field.

Counting requires constant additional state: one integer per direction, updated once per operation. Summing R successful and partial calls costs O(R), excluding the I/O those calls perform. Lean's `bytePartition` proves that concatenating two lists of returned sizes preserves their additive total. This formalizes a split-or-combine property of the observer. It makes no assumptions about how the TCP stack groups calls.

## Lab 3 · Compute a prediction and one accounting edge case

First calculate the client and server payload deltas from the four share lengths. Then suppose a read returns three bytes with EOF, a write reports two bytes along with a short-write error, and a later read returns none. How many bytes did the wrapper observe altogether?

Hint. Count the sizes returned by each operation. Treat the two stream directions independently until the final total.

Solution. The share deltas are 1,184 outbound and 1,088 inbound from the client's perspective. The partial operations account for three read bytes and two written bytes, a sum of five. A zero return contributes zero. The Go test exercises the first two calls and the Lean lemmas `shortIoFixture` and `shareOverhead` check the arithmetic. The Python test verifies that the measured median outbound gap was exactly 1,184 bytes for this comparison.

# Chapter 5 · Compare one paired block at a time

Putting all runs of one group before all runs of the other could confound group choice with machine state. We instead run two nearby connections per block, one per group, assigning order with a recorded seed. Both use the same certificate, both servers remain up throughout the batch, and five connections per group warm the experiment before measurement. Each measured Go connection uses a fresh TCP socket and TLS context. The reverse interoperability probes are separate from the timing comparison.

The timer starts at the Go client's TLS Handshake entry and stops at return. It includes local scheduling delays, runtime activity and both endpoints' contributions to the handshake. A new Go process is launched for each probe, but its startup and dial occur before this timer. It follows that the result describes fresh TLS setup on this local configuration, not application request time or algorithm throughput in isolation.

The analysis calculates hybrid minus classical within each nearby pair, then takes the median of those differences. An additive delay shared by both measurements of a block cancels mathematically. Real load changes need not be additive or shared, which is why pairing reduces one source of ambiguity without removing all timing variation. The median of the within-block differences need not equal the difference of the two group medians. Python resamples the paired differences 4,000 times, computes a median for each resample, and reports the 2.5th and 97.5th percentiles. This is a descriptive bootstrap interval for one batch under an exchangeability approximation. Adjacent blocks may be dependent, and the interval is not a forecast for another machine.

In the first batch the classical client wrote a median 305 bytes and read 793. The hybrid client wrote 1,489 and read 1,881. These directional median differences agree with the share-only prediction. The separately generated second batch had the same outbound difference and a median inbound difference of 1,088 bytes. In both batches the observation concerns the specific client records and read boundary in this lab.

```
Batch           Classical median    Hybrid median    Paired median delta
First                 0.580 ms          0.777 ms                 0.161 ms
Replication           0.579 ms          0.753 ms                 0.192 ms

Paired bootstrap interval
First                 [0.129, 0.265] ms
Replication           [0.116, 0.224] ms
```

At least one block in each batch had a negative paired timing difference. Report the full table before interpreting the median. The sample comprises thirty pairs per batch, with the second batch using a new local server process and fresh certificates on the same host. Neither batch spans multiple hosts or networks. For B bootstrap draws over N paired blocks, the straightforward implementation uses O(B N log N) time from sorting samples for the medians, plus sorting B medians for the reported percentiles. It uses O(B + N) extra storage beyond the raw observations.

## Lab 4 · Recompute the effect and invalidate an incomplete sample

Use the classical and hybrid durations (5, 7), (10, 8) and (9, 12) in arbitrary time units. Calculate the median paired difference. Then remove the last hybrid measurement and explain how the analyzer should respond.

Hint. The sampling unit is the pair. A missing measurement changes the definition of the sample.

Solution. The deltas are 2, -2 and 3. Their median is 2. A block missing one group makes the whole input invalid in this lab. The implementation explicitly checks for both missing entries and repeated group records inside a block. The archive includes a test that reconstructs both the toy result and the first batch result from CSV. Lean's `pairedFixture` checks the toy median, and `noSharedOffset` establishes why an additive block delay common to both measurements cancels. None of these theorems assumes that real scheduling delay has that simple form.

# Chapter 6 · Reproduce the experiment and challenge the claims

Build and test the Go probe, then run the Python harness from the volume root. Pick an output directory you can keep alongside the published evidence. The archive includes two raw datasets. The tests use the included raw dataset by default and demonstrate deterministic reanalysis. A rerun of the network experiment creates new timing and signature observations, so byte-for-byte equality of the raw runs is not an acceptance criterion.

```
scratch=$(mktemp -d)
(cd code && go test ./... && go build -buildvcs=false -o "$scratch/probe" .)
python -B code/lab.py --client "$scratch/probe" \
  --out "$scratch/results" --pairs 30
python -B -m unittest discover -s code -v
(cd lean && lake build)
```

A follow-up for a deployment team is to test whether the observed byte delta remains close to the share payload delta after replacing the single leaf with a fixed longer certificate chain. A chain-dependent common increase in both modes predicts the same difference, up to small record and signature effects. Changes in record boundaries could change the observed deltas even with identical share encodings. Freeze both endpoint versions, use a recorded chain and define a tolerance before rerunning. Then vary one parameter at a time. If the difference moves outside the tolerance, inspect the configured protocol and observed handshake boundary first. Document the outcome even when it disagrees with the original expectation.

A second question is whether the paired time effect persists across machines. Use the same evidence fields, command options and collection window, but treat each machine and test day as a block of experiments. Compare paired medians across those groups. A stable positive shift would support a deployment estimate for those machines. A changing sign or a large spread would argue for reporting a distribution by host. The current evidence establishes a particular loopback interoperability result and a cost snapshot. It does not measure public-network latency, certificate ecosystem interoperability, side-channel behavior or cryptographic strength.

# Sources

[IETF RFC 8446](https://www.rfc-editor.org/rfc/rfc8446), Sections 4.2, 4.4 and 5, defines the TLS 1.3 negotiation, authentication and record layers. [IETF RFC 10024](https://www.rfc-editor.org/rfc/rfc10024), Sections 4 and 7, specifies the hybrid share encodings and registry values. [NIST FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) is the standard for ML-KEM.

The [OpenSSL 3.5 client guide](https://docs.openssl.org/3.5/man1/openssl-s_client/) documents the certificate and group options. The [OpenSSL 3.5 server guide](https://docs.openssl.org/3.5/man1/openssl-s_server/) documents loopback binding, group policy and session ticket settings. The [Go 1.26 TLS package](https://pkg.go.dev/crypto/tls@go1.26.0) documents CurvePreferences, verified chains and ConnectionState.CurveID. Primary sources were checked on 1 January 2027. The exact tested versions and replication receipts accompany the code.
