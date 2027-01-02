import VersoManual
open Verso.Genre Manual

#doc (Manual) "Reproducing Privacy-Preserving Logs" =>
%%%
authors := ["AItoBit"]
%%%

# Choose a field contract before choosing a logger

A support team needs to know whether a worker retried or rejected input. The full exception message may include a customer identifier. Removing every diagnostic eliminates that exposure but also removes context useful for triage. A tool that retains only a small diagnostic vocabulary and bounded synthetic correlations can make the tradeoff explicit. We test that decision with three logging libraries before drawing a conclusion about the policy.

The laboratory implements two policies over the same labeled fixtures. The minimal policy keeps the event class only, together with the public fixture key. The review policy also keeps an enumerated diagnostic and a synthetic correlation if they pass their respective validators. Both discard the private identifier and the unstructured message before invoking the logger. We count omitted diagnostics and retained synthetic identifiers and compare exact projections across Java, Python and Go.

You should be comfortable reading records with named fields and running programs from the command line. Familiarity with structured JSON logs is useful. Begin by tracing a single row, then follow the three adapters and the oracle, and finish by changing one field's classification while keeping the input values fixed.

# Separate field provenance from string shape

Each input record has a public fixture identifier, an event from a three-member vocabulary, an optional diagnostic, an optional synthetic correlation, a private identifier and a message. The fixture file also contains two columns that specify independent expected approved values. The shell strips these columns before passing the workload to the implementations. Otherwise an adapter could simply echo the expected answer instead of implementing the policy.

At fixture case 01, the event is start, the diagnostic is retry, the designated correlation is trace-001 and the private identifier is USER-A01. Minimal emits the case and event. Review additionally emits retry and trace-001, leaving the private identifier and message out of the output. In case 06, the correlation field contains USER-A06 instead of a valid synthetic correlation. Review can keep retry but must suppress that field. The private identifier is never consulted by either output projection.

The event and diagnostics compare literal tokens against small allowlists, with no case folding. The public fixture identifier must match the prefix and digit count fixed by the generator. The review correlation must have the exact prefix trace followed by a hyphen and three decimal digits. In the labeled corpus this token denotes a synthetic identifier. Matching that syntax is not evidence that an arbitrary production identifier is safe. The production contract must separately establish ownership, retention, access permissions and whether correlations may connect data across sessions. A private value can look like a permitted token. Field provenance is a premise of this exercise.

In particular the message may contain the literal spelling of an otherwise recognized correlation. Scanning the message for tokens and re-emitting matches would violate the stated policy. These adapters do not inspect the message to reconstruct anything. They build a new object from named fields. Unknown event classes are refused, rather than copied into a seemingly well-formed record that could expose unknown raw text.

# Send approved data to three independent logging APIs

The [Python adapter](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21P-reproducing-privacy-preserving-logs/code/run.py) builds a dictionary and serializes it with the standard JSON library. A stream handler receives the serialized projection, and the logger does not propagate to parent handlers. The logger has never received the private fields. Passing an unredacted dictionary to a handler and filtering only at output would be a different design, since another installed handler could see the original record.

The [Go adapter](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21P-reproducing-privacy-preserving-logs/code/main.go) passes explicitly enumerated attributes to a slog JSON handler. That handler adds its usual metadata. The comparison recognizes the timestamp, severity and fixed message separately and checks the remaining security-relevant fields exactly. A difference in timestamp representation does not indicate a policy disagreement. A newly retained diagnostic or an extra payload key does. Binding the comparator to the schema prevents a normalization step from accidentally deleting a violation.

The [Java adapter](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21P-reproducing-privacy-preserving-logs/code/Redact.java) creates a JUL logger with parent handlers disabled and a local handler that prints the safe payload. Its small encoder appends only validated ASCII values from the fixed grammars and allowlists. In this restricted domain none can contain a quotation mark or a control character. Do not extend this encoder to arbitrary strings without introducing a general-purpose JSON serializer. The code is structured to make the boundary between selecting values and emitting the approved object visible.

The adapters scan a record once and retain at most a fixed number of approved string values. Each policy decision is linear in the length of the supplied row and no history is needed. The capture harness stores output in memory for comparison. Throughput, crash logging, input Unicode edge cases, and transport security are outside this fixed synthetic TSV study. Go's scanner limit, Python's I/O and the Java reader are not specified to handle arbitrary malformed encodings identically. The tested contract is the supplied ASCII fixtures with a narrowly defined invalid-event test.

# Define the result before counting it

An omitted diagnostic has a nonempty input diagnostic field and no diagnostic field in the output. A retained synthetic correlation is an emitted correlation in the independently labeled eligible set. The report also checks that no fixture private identifier occurs anywhere in any output record. Each emitted attribute is compared against the expected event, case and approved payload, so omission of an entire record cannot reduce the apparent leakage count. Invalid events produce no output on the single-record negative input.

Across twelve records, ten input diagnostics are present. Minimal omits all ten and retains no correlations. Review retains eight diagnostic entries, omits two, and retains seven approved synthetic correlations. Both policies preserve zero fixture private identifiers. Each language executes both policies on the same records. The [summary](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21P-reproducing-privacy-preserving-logs/evidence/summary.csv) records the six real observations. These are execution counts, not estimates of prevalence in deployment. No timing or production guarantee is inferred from them.

A counterexample can be more useful than a higher percentage of retained diagnostics. Case 04 has an unrecognized raw diagnostic with private-like text, alongside a valid synthetic correlation. Case 11 gives a diagnostic whose spelling differs by capitalization. A filter that merely tests whether the diagnostic field is populated would retain both. Our expectation removes the diagnostic but keeps the valid correlation independently. If a runtime instead deletes the entire record, the row-count check catches the error.

# Relate the executable policy to a small proof

The [Lean model](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21P-reproducing-privacy-preserving-logs/lean/Redact.lean) represents the diagnostic and correlation after validation as options. The mathematical projection copies the public event and either preserves these validated options in review mode or drops them in minimal mode. It has no fields for untrusted free text. In `private_invariance`, replace the private identifier and message by arbitrary strings and unfold the projector. None of the selected components changes, so the records are definitionally equal. The theorem `minimal_drops` verifies both absent fields in minimal mode. `review_preserves` states exactly the fields review is allowed to keep. The hypothesis in `absent_not_invented` prevents an absent validated correlation from appearing in the modeled output.

This proof does not verify the raw validators, JSON syntax in a production logger, logger versions or which processes can access disk. Those claims require separate arguments or checks. The test parses every emitted JSON line and compares it against independent labels. The Lean property is stronger than a finite test of messages for the given projector, and narrower than a proof of three complete logging stacks.

# Reproduce and investigate

Run `bash code/check.sh` on Linux with Python, Go and a JDK. It builds Java and Go, records tool versions, executes all six adapter-policy combinations, and runs the invalid-event fixture. The same script saves all raw per-adapter logs and the counted summary. Run `cd lean` and then `lake build` for the independent proof library. Neither reproduction command needs real identifiers or access to an external log collector.

One follow-up asks whether expanding the diagnostic vocabulary preserves utility without admitting private material. Freeze a labeled control corpus with independently selected exception classes and messages. Compare exact field policies before and after adding new diagnostic codes. One explanation is that new fields encode recurring problems without raw content. Another is that the apparent gain comes from reconstructing private keys embedded in unstructured text. A record containing synthetic sensitive material that now survives is a falsifying case for the latter change's privacy claim. Keep the same workload and count projected records before estimating the benefit of new diagnostics. Agreement in three adapters does not resolve whether the new diagnostic deserves to be classified as public.

# Exercises and solutions

**Trace two projections.** Predict case 01 under minimal and review. The first emits event and fixture key. The second adds the approved retry and trace-001. All three adapters reproduce this result and the Lean statements `minimal_drops` and `samples` capture the corresponding model. Verify the exact key set with the comparison script rather than searching for a substring.

**Reject correlation from the wrong source.** Inspect case 06 and change only the free message. Its public projection is stable and still lacks a correlation. The structured correlation fails the validator. The proof `private_invariance` establishes independence of changes to both ignored fields, while `absent_not_invented` shows the validated empty value cannot become a public correlation. Run the fixture in all three languages and verify the omitted key.

**Count loss without censoring records.** Report the number of omitted diagnostics and retained correlations for one policy. The denominators are twelve logged records and ten records with diagnostics, and the Python harness independently checks the projected record count, identities and keys. Compare the summary rows for three runtimes. The minimal projection theorem explains its case count, and the review theorem applies on the accepted diagnostic and correlation options. A logger that drops case 04 entirely would fail the row-level check even if its aggregate count looked better.

# Primary references

The [Python 3.12 logging documentation](https://docs.python.org/3.12/library/logging.html), [Go slog API](https://pkg.go.dev/log/slog) and [Java 21 Handler API](https://docs.oracle.com/en/java/javase/21/docs/api/java.logging/java/util/logging/Handler.html) define the logging interfaces used in these adapters. The [Lean 4.19 reference](https://lean-lang.org/doc/reference/4.19.0/) covers the proof checker. Sources consulted 2 January 2027. The execution log records the versions installed by CI.
