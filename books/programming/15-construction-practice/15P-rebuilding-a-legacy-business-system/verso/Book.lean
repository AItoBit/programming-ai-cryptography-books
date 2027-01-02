import VersoManual
open Verso.Genre Manual

#doc (Manual) "Rebuilding a Legacy Business System" =>
%%%
authors := ["AItoBit"]
%%%

# Recover the specification at the boundary

A nightly accounting job applies a basis-point rate to each signed ledger line and emits a receipt. A Java port agrees with the original program until it sees a credit at an exact half cent. A database rewrite seems correct until the machine stops after writing a batch and before acknowledging it. Migrating this job requires a contract for the input, the arithmetic and the effect of replay. In this book you will build an original small COBOL system and port its calculation to Java and SQL. All three run on the same records. You need loops, integer division and an introductory idea of transactions.

The project treats a receipt as a synthetic posting, with no assertion about real accounting rules. Every record begins with a four-character ID and an explicit plus or minus sign. Six digits provide a magnitude in cents, and five digits represent a rate in basis points between zero and ten thousand. Up to six characters of uppercase ASCII, digits and spaces form a memo. The first sixteen positions are required. Padding spaces after that prefix are stripped from the right. Ledger IDs remain strings so that zeroes at the front survive a round trip.

There are three independent implementations of the decoding and arithmetic. The tests present them with the same ASCII strings. All produce either a rejection or a canonical record consisting of the ID, integer charge and memo. The restart lab gives each stream its own SQLite database with a common receipt contract. This makes it possible to compare the three ports at the same durability boundary as well as at the arithmetic boundary.

# Round each signed line once

Let c be the magnitude in cents, and let r be the nonnegative basis-point field. The exact magnitude of the charge is c times r divided by ten thousand. Write the numerator as ten thousand times q plus remainder t. The remainder is between zero and 9999. Nearest-cent rounding with ties away from zero increments q precisely when t is at least five thousand. Equivalently, add five thousand to the numerator and take the integer quotient. Restore the original sign afterwards. This convention is symmetric about zero, and negative zero has the canonical spelling zero.

For a debit of 101 cents at 5000 basis points, the exact charge is 50.5 cents, which rounds to 51. The credit at the same magnitude rounds to negative 51. A credit of one cent at 4999 basis points rounds to zero. At 5001 basis points it rounds to negative one. These near-boundary cases distinguish common policies even when regular values agree. In particular a language operation which rounds a negative tie toward positive infinity would incorrectly return negative 50 in the first credit case.

The maximum product is 999999 times ten thousand. Adding the rounding offset still fits signed 64-bit integer arithmetic. The COBOL implementation computes a positive integer quotient in decimal arithmetic before applying a sign. Java constructs the exact decimal rate through BigDecimal, multiplies the signed cents and explicitly selects `HALF_UP` with a scale of zero. SQLite computes the integer quotient on a nonnegative product before applying the sign. That ordering avoids silently relying on a division rule for negative operands. The textual fixture lists both halves and the maximum bound independently from the three formulas.

# Establish equality of the decoded record

Trace the positive-tie line in the fixture. The fixed prefix contains the ID 0001, a plus sign, the six-digit magnitude 000101 and the five-digit rate 05000. The memo is BOOKS followed by one padding space. The accepted receipt is ID 0001, charge 51 and memo BOOKS. Removing the padding changes the source protocol's presentation and preserves its canonical contents. Removing a digit from the prefix instead shifts the field boundary. A valid parser must check width, signs and decimal ranges before performing numeric conversion.

The COBOL program moves fixed columns into named fields. Its alphabetic bound checks assume the ASCII runner described in the reproduction record. The Java port captures those columns with a bounded grammar. The SQL port uses substrings, character predicates and an integer range check. SQL casts alone would silently accept some malformed values, so the decimal predicates guard the cast. An invalid sign, out-of-range rate, truncated prefix, nonnumeric magnitude and oversized memo all have separate fixture rows. An embedded memo space remains meaningful.

For n records within the stated fixed-width frame, each parser and calculator does linear work and needs constant extra memory per streamed record. The SQL fixture driver materializes its input table, requiring linear storage. That implementation boundary matters if the parser is reused on much larger streams. The golden fixture stores raw strings with their spaces and an independently evaluated receipt or rejection alongside each. It provides exact boundary cases, not an estimate of the defect rate of a migration.

# Make restart behavior observable

Each accepted receipt contains an identity and a canonical source. The journal table has one row per ID. Insertion of a new ID changes that row only. Repetition of the same source, charge and memo returns the existing logical state. If any field differs under that ID, the trigger raises a conflict. This comparison includes the validated source fields because two different amounts can round to the same integer charge. A deduplication rule that remembers just the result would erase that discrepancy.

Consider a first transaction that commits three receipts. A second transaction then writes three more but closes before commit. On reopening, exactly the first three exist. Now replay the whole stream. The first three receive duplicate acknowledgments, the other valid IDs are inserted and the padded alias of the first record matches its canonical source. Replaying the stream once more leaves the same rows. Finally stage a new ID before sending a conflicting replay in one transaction. The trigger aborts the statement and the caller closes without commit, so the new ID from that transaction also disappears.

A durable unique key is essential. An in-memory seen set disappears on restart, and a check followed by an unprotected insert leaves a race between separate writers. In this lab the primary key and the trigger are evaluated by SQLite in one insertion statement. The successful transaction includes all its new receipts. Index lookups take logarithmic work under the B-tree model for distinct ledger IDs, and persisted receipt storage is linear in their number. This experiment closes a live connection with an uncommitted transaction. It does not induce filesystem corruption, power loss, or failures in an external downstream system.

# Prove the core rules and test the ports

The Lean file `lean/Ledger.lean` names the unsigned quotient rule `rounding_split`. The proof uses the integer division remainder bound and splits at five thousand. If the remainder is below that threshold, adding five thousand stays below ten thousand. If it meets the threshold, the sum lies between ten thousand and fifteen thousand exclusive. Exactly one quotient increment follows. The lemma `credit_reverses` restores the sign using the definition of the signed model. The executable implementations realize this rule through different numeric APIs.

To prove `pad_preserves`, first evaluate a list of only spaces. The empty list has empty trimmed output and adding a space at its front preserves that result. Then induct on a memo. The full suffix trims the same way with or without padding, so the head applies the same decision in each version. This proof concerns characters and the specified trailing-space operation. Tests cover actual record positions and text encodings.

The journal model represents storage as a function from ID to optional receipt. Writing at an ID gives that key the new value by definition and leaves the other keys unchanged. The theorem `replay_after_insert` uses the lookup at the written key to evaluate idempotent replay. The theorem `conflict_refused` uses the hypothesis that the new receipt differs. These are proofs about the logical state transition. SQL transactions, compiler behavior and process boundaries are checked by the test harness. Assertions about durability beyond the experiment would require additional evidence.

# Laboratory and exercises

Run `bash code/check.sh` at the volume root. It compiles the two native-language programs, runs the third implementation inside SQLite, feeds a shared fixture and reopens three on-disk journals. Read `evidence/cases.csv` to compare each accepted and rejected case. The logging of tool versions separates the versions actually involved from the API references.

**Rounding.** Calculate the two receipts for a debit and credit of 101 cents at 5000 basis points. Explain what happens to a credit of one cent just below the tie.

**Padding.** Show that a line with memo BOOKS and another with one extra padding space have the same receipt. Change a required digit or rate to make the test reject a line.

**Recovery.** Predict the count after a committed prefix of three receipts, after discarding an uncommitted suffix, and after replay of all unique receipts in the fixture. Predict the fate of a staged new receipt in the transaction that has a conflicting duplicate.

# Worked solutions

**Rounding.** The debit and credit are 51 and negative 51 cents. The product for the below-tie credit is 4999 and becomes zero after rounding. `half_pair` and `below_half_credit` check the results in Lean. The positive-tie, negative-tie and below-half cases execute the corresponding COBOL, Java and SQL paths.

**Padding.** The trailing space contributes no memo character to the canonical receipt. Both records keep ID 0001 and the charge 51. `alias_solution` checks the concrete trimming equality and `pad_preserves` proves it for appended spaces generally. The trimmed alias restores no additional row. The malformed-digit and rate-overflow cases independently exercise refusal in every implementation.

**Recovery.** There are three durable receipts after the prefix and still three after the unfinished suffix. There are seven distinct receipts after the full replay. The new receipt staged in the conflicting transaction is discarded when the transaction closes without commit. The retention, repeat and mismatch assertions run independently for all three input streams. Theorems `replay_after_insert` and `conflict_refused` establish the exact matching and conflicting logical cases. Transaction scheduling itself is tested on SQLite.

# What would refute the migration?

The narrow claim is that these implementations agree on this fixed-width, exact-cent receipt contract and that restart under its duplicate policy leaves the expected committed state. A single differing accepted observation or a conflict that leaks a staged row refutes the corresponding claim. The fixture is deliberately small and fixes its cases in advance. It does not provide an empirical failure rate or represent a production workload.

An extension would separate parse disagreements from arithmetic disagreements on a held-out generated corpus of valid records and one-field mutations. Compare an exact-decimal oracle with an integer oracle that is implemented independently. The first hypothesis predicts errors near half-cent boundaries when decimal precision is changed. The second predicts errors at the fixed-field and memo boundaries when formats are changed. Count disagreements by cause and retain the smallest source record in each class. For recovery, vary the process failure point relative to commit and acknowledgment and record database versions and storage durability settings. These are proposed measurements.

The GnuCOBOL Programmer's Guide defines the field pictures and numeric intrinsic functions used here. Java SE 17 documents BigDecimal and `HALF_UP`. The SQLite documentation defines arithmetic operators, transactions and UPSERT. The accompanying repository bibliography links the checked references and the evidence files identify the exact runner toolchain.
