import VersoManual
open Verso.Genre Manual

#doc (Manual) "Safer Inputs by Construction" =>
%%%
authors := ["AItoBit"]
%%%

# Give a configuration reader a narrow contract

A local worker takes a port number, a worker limit and an optional private label. One file omits the port. Another spells it explicitly but leaves the value empty. If the reader treats those files the same way, an operator can believe they configured the service when it is actually using a default. A third file puts private text where a key should be. Printing the unknown key in an error would copy data from an untrusted input into a diagnostic channel.

We will write one reader in Rust and one in TypeScript. Both accept the same bytes, enforce bounds before constructing a usable configuration, and emit the same small set of error codes. A Python integration suite sends the same corpus to both executables. Lean formalizes the value-domain rule and the public diagnostic projection of a fault. The project addresses configuration parsing in a local application. There is no network service listening on the configured port.

You should know integer comparisons and the difference between bytes and text. Knowledge of Rust's result type or TypeScript's discriminated values will help you read the implementations. Begin by tracing the empty and explicit cases. Then run the fixtures, including malformed bytes that cannot conveniently be represented as an ordinary text file.

# Define the byte and line boundary

The reader accepts at most 4096 bytes. A 4097-byte buffer or limit on input reading is enough to distinguish a stream exactly at the bound from a longer one. It processes no more than that amount even if the other end keeps writing. This is a byte limit. UTF-8 sequences may take more than one byte, so a character-count rule applied after decoding would describe a different resource contract. Detecting whether enough data have arrived still requires either an end-of-file indication or the extra byte. The local command does not set a wall-clock timeout on standard input.

Once the byte bound passes, require the entire input to be valid UTF-8. Rust uses the standard conversion that rejects invalid sequences. TypeScript uses a fatal TextDecoder. Configure the decoder to preserve an initial byte-order mark instead of treating it as an invisible header, making the first key comparison consistent across languages. Neither implementation substitutes an error character into the data. In their plain form, Unicode names and byte-order markers are outside the stated grammar even if they decode correctly.

Split valid text at line-feed characters. Empty lines and lines starting immediately with a hash are ignored. Carriage returns are rejected to keep the grammar unambiguous and portable within this project. To accept Windows line endings later, first define where a carriage return may appear, then extend both implementations and the shared tests. Treating carriage returns as harmless everywhere would also permit them inside a value. In this edition the grammar rejects both carriage returns and unknown escape conventions.

An assignment has a recognized key, the first equals sign and its literal value. Whitespace is not trimmed. There are just three keys. `PORT` takes one to five ASCII digits with numeric value between 1024 and 65535. `WORKERS` takes the same decimal grammar with value between one and 32. `LABEL` accepts one to 32 ASCII letters, digits, underscores or hyphens. Every optional field can be omitted. A second assignment to any recognized key causes an error, even if its value repeats the first. This avoids needing a precedence rule and makes a duplicated edit visible.

# Follow missing and empty values by hand

Start with no bytes. The parser creates the defaults and sees no assignment, so its result has port 8080, four workers and no label. With an explicit line `PORT=1024` and an explicit line `WORKERS=1`, the types hold the lower accepted bounds. With `PORT=` the equals sign exists, but the decimal grammar fails. The application receives no configuration. A port of 65536 uses valid ASCII digits and still fails because its value exceeds the allowed range. Likewise worker count zero fails despite being a syntactically valid numeral.

The Rust implementation narrows the port to a private `Port` wrapper over an unsigned 16-bit value and the worker count to a private `Workers` wrapper over an unsigned byte. These private constructors are reached only after range checks or by the explicit default initializers. In TypeScript the parser produces branded numeric types with module-local marker symbols. A brand instructs the type checker; it cannot protect against deliberate misuse of a type assertion elsewhere. Keep the conversion within the checked constructor boundary and validate external input at runtime. The public configuration returns a Boolean for label presence and has no path that emits the label text.

[Saying what the application needs](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21U-safer-inputs-by-construction/code/config.rs) is easier when it consumes validated fields instead of arbitrary strings. The worker loop can use its small count without parsing strings again. The [TypeScript reader](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21U-safer-inputs-by-construction/code/config.ts) provides the same public projection. A validated port does not promise that the host will let an application bind that address or that another service has not taken it. Parsing and resource allocation are separate operations.

# Use types to make negative cases legible

Work through the line `WORKERS=04`. It has two digits and the value four. The grammar allows leading zeros, so the projection is exactly four, not a string that carries alternative base syntax. A leading plus sign is rejected because the grammar permits digits only. A numeric suffix is rejected before conversion. The upper token length of five also gives a small fixed cost for each numeric parse and prevents dependence on arbitrary-precision numbers or parser error text.

The labels are local metadata, not credentials. The parser validates their syntax, records a presence flag and discards the raw content. A later component that genuinely needs a label value can return a private type and suppress its normal display. This API intentionally does not need that value. Reducing the surface of the returned data is more reliable than trying to remember which output functions should redact a string.

Rust tracks recognized keys with a three-bit set, and TypeScript with a set of three possible literal values. Both perform a left-to-right scan and stop at the first detected error. The error stage is deterministic: size, encoding, line grammar, key recognition, duplicates, then field constraints. Size and encoding describe the entire input; after that, the first offending assignment in source order wins. This diagnostic contract is useful when several errors occur simultaneously. More verbose reporting would need to state its own precedence and privacy rules.

In the bounded domain, the parsers traverse the input a constant number of times with time proportional to the allowed bytes. The Rust parser takes slices of the decoded text and does not allocate for each value. The TypeScript decoder produces a JavaScript string and split produces line views or copies according to the implementation. Even if strings are copied, the total input is small and linear in the bound. Read calls themselves may block on an attached pipe. Complexity in terms of byte count should not be confused with waiting for input from another process.

# Keep diagnostics independent of the input payload

A fault is an enumerated category. Its formatter chooses from fixed literals such as `ERR encoding` and `ERR duplicate`. It does not include the original key, the raw value, bytes from the decoder, a substring of the file or exception text. The process returns status two on a handled rejection, leaves stdout empty and writes a single diagnostic to stderr. Success returns status zero and a projection whose fields have already been checked. This gives a caller a simple control-flow contract.

If a malformed file begins with `PrivateValue_X` where a key was expected, the only diagnostic is `ERR bad-line`. If it instead begins with `PrivateValue_X=secret`, the category is `ERR unknown-key`. These diagnostics intentionally report different categories. They reveal that a syntactic or semantic check failed and may reveal the first failure class. The privacy statement is that the content is absent from the error projection for a fixed fault class. Hiding all observable distinctions, including timing, would be a substantially different contract.

The Lean theorem `omits_raw` captures the equality of the diagnostic projection for two arbitrary byte payloads given the same fault. That result follows by definition because the diagnostic matches only the category. Executable evidence then checks exact output and error bytes for generated private keys and malformed lines. The Lean library does not model UTF-8 byte decoding, process output buffering or the Rust and JavaScript implementations. We require strict decoders, bounded reads and cross-language tests for that part of the correspondence.

# Prove the bounds in a smaller model

The [Lean library](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21U-safer-inputs-by-construction/lean/Config.lean) represents a field input as either absent or an explicit natural number. Absent inputs produce the chosen fallback. In `default_policy` this follows directly from the definition. If the explicit case returns a value, `explicit_bounded` proves that it lies between the lower and upper bounds. Unfold the definition and split on the bounds predicate. If it holds, equality of the successful option values gives the result. If it fails, none cannot equal a successful result. The theorem `explicit_rejected` proves that branch under the failing hypothesis.

The byte grammar is deliberately outside this numeric model. For a malformed numeral the parser rejects before it reaches the explicit natural case. The port and worker example theorems check the concrete boundaries using the same mathematical transition. The defaults 8080 and four are inside their respective ranges by inspection. An extension with configurable fallbacks must check that premise rather than assuming that any fallback supplied by a caller is safe.

# Run the same contract in both languages

From the volume directory run `bash code/check.sh`. The script installs Rust 1.85.1 if necessary, compiles the Rust reader as a warning-clean 2021 crate, and uses TypeScript 5.8.3 with strict checking to produce JavaScript for Node. It archives the resolved npm lock and the tool versions. Then it executes the separate binaries. [Fixture inputs](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21U-safer-inputs-by-construction/data/cases.json) include missing fields, two numeric edges per field, duplicate keys, invalid syntax, a byte-order mark and labels that must not appear in output.

The Python driver adds truncated, overlong and invalid UTF-8 sequences as byte strings. It checks exact behavior for a file at the byte limit and rejects one byte more. A long invalid sequence is classified by the size error before it reaches a decoder. The numeric sweep checks every worker candidate from zero through 36. Finally the privacy loop supplies 32 different private spellings in unknown keys and malformed lines. For every run it compares exit status, stdout and stderr, not only a substring of the error message. Together these provide 130 shared inputs.

The implementations have different token validators and I/O runtimes. Shared fixtures catch inconsistencies between them and explicitly check the expected answers, so a common error is not hidden by simple agreement. They are still finite. A parser could behave incorrectly on a byte sequence outside the suite. A larger test could enumerate short near-valid byte strings and retain minimized disagreements. Do that only after fixing the grammar and the exact output contract, or generated examples will magnify uncertainty about expected behavior rather than finding defects.

# Exercises and solutions

**Trace defaults and explicit bounds.** Predict the results for an empty file, `WORKERS=1`, `WORKERS=0` and `WORKERS=`. The first gives default four workers. The second gives one. The third and fourth both report `ERR workers`, for different internal reasons. Run the shared suite or pipe those strings into each implementation. The Lean theorems `default_policy` and `worker_edges` cover the corresponding absent and numeric cases; the byte lexer distinguishes the empty explicit token.

**Reject a decoder ambiguity.** Feed a comment containing the bytes hexadecimal ED A0 80 after the hash. They encode a surrogate code point that is invalid in UTF-8. Both readers reject the complete byte input before selecting comments. In the Python driver the fixture is called `unpaired`. A tolerant decoder may replace broken bytes by a replacement character. That would give a different answer from the strict reader, so an implementation that drops the fatal option would be caught by this fixture. The formal diagnostic projection shows that reporting the encoding category cannot insert those bytes into the modeled message.

**Keep a private marker out of stderr.** Take a missing-equals line and replace its spelling by a different private marker. Each outcome should have only `ERR bad-line` on stderr and status two. The executable loop checks dozens of those pairs. `omits_raw` formalizes their agreement for that fixed category, independently of the form of the payload. If you modify the publicly visible category to include the rejected token, the same test detects the change.

# Propose a falsifiable grammar extension

Would accepting carriage-return and line-feed pairs exclusively at end-of-line preserve parity across the two implementations? One hypothesis is that a small shared normalization rule is sufficient. A competing hypothesis is that preserving byte limits and detecting stray carriage returns expose disagreements in the two readers. Keep the byte boundary fixed, change only the accepted line separators and generate adversarial grammar cases involving a carriage return split across two read operations. Require all formerly accepted files to keep the same projection and capture a minimized counterexample when a new expected file is decoded differently. No library or language claim is needed to decide the outcome of that experiment.

# Primary references

The Rust standard library documents [strict UTF-8 conversion](https://doc.rust-lang.org/std/str/fn.from_utf8.html). The WHATWG [Encoding Standard](https://encoding.spec.whatwg.org/#interface-textdecoder) defines TextDecoder's error modes and byte-order-mark behavior. The [TypeScript compiler package](https://www.npmjs.com/package/typescript/v/5.8.3) identifies the checker version and the [Lean reference](https://lean-lang.org/doc/reference/4.19.0/) describes the proof toolchain. Consulted 2 January 2027. The test logs retain the exact versions used in the executable comparison.
