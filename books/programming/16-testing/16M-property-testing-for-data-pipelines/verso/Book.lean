import VersoManual
open Verso.Genre Manual

#doc (Manual) "Property Testing for Data Pipelines" =>
%%%
authors := ["AItoBit"]
%%%

# Preserve the parts that look empty

A data pipeline reads a JSON record holding batches of signed observations. Batches may be empty. A consumer counts completed batches, so one empty batch still carries information. A flat export that joins numbers with commas can lose that distinction. The reader must keep the number of groups as well as their values. This book designs a format contract, compares independent implementations in Haskell, Scala and Python, and asks a generator to find and shrink a violation. You need familiarity with lists, maps and elementary automated tests.

A record has a nonempty lowercase ASCII key and an ordered list of groups. Each group is an ordered list of integers between negative 2147483648 and positive 2147483647. Duplicates are meaningful. JSON presents an object with a key and an array of arrays. The counted wire presents the key, a decimal count and one field per group, separated by vertical bars. Within a group, commas separate decimal elements. The key excludes both separator characters. These choices make it possible to locate the fields without choosing a general escaping convention.

# Trace both directions with an empty example

The JSON record with key a and no groups becomes a followed by a separator and zero. The record with the same key and one empty group has count one and an extra trailing separator. A reader that discards trailing empty fields loses the only group. The check compares the count against the number of fields it actually obtained. The middle-empty case with two groups, an empty group and a group containing zero, has wire representation a, bar, two, two bars and zero. Both bars after the count matter. The decoded first group remains empty. The second contains a single element whose value is zero.

Starting from a valid record, write its number of groups, then write the group fields in order. Write one token per member within every nonempty group. On the way back, split on the outer separator without discarding empty terminal fields. Verify the declared group count, decode each field, and check the numeric range. For every group, the encoder supplies exactly one field that decodes to the same group. For every number, ordinary signed decimal notation has a unique written form in the emitted subset. It follows that the whole typed record survives a round trip. The proof assumes numbers, separators and field starts already satisfy the contract. Invoking it on damaged or arbitrary wire text would miss a parsing obligation.

The encoders take time linear in the bytes emitted when numeric width is bounded. Parsing proceeds linearly in the validated field and member counts. The test runner stores the corpus and all of its outcomes, which requires linear storage in their total size. A streaming transport could process one line at a time. It would still need to report which revision and seed produced a failing line.

# Test the producer as well as the reader

The experiment separates a generator's data domain from a parser's accepted syntax. The valid generator chooses a key from a short fixed alphabet and a group count between zero and four. Each group independently contains zero to four members. Members are chosen from a small signed range and both signed 32-bit endpoints. A seed fixes the sequence and allows the artifact to be regenerated. Handwritten rows add the smallest cases and a deliberate out-of-range number. Add a key containing a separator as a second schema violation. These rows belong in the rejection cohort. If they leak into the positive generator, a failure to round trip does not refute the codec's claim on valid records.

Python writes one JSON line per input and obtains its reference result by passing the typed value through both conversions. Haskell parses each line through Aeson, emits its own wire form and checks the inverse. Scala uses Gson to parse each line and an independent reader to recover fields. Compare both the normalized records and the wire strings to Python. Normalized JSON object equality makes irrelevant key order harmless. Byte equality of the wire catches differences in field framing. Comparing both avoids letting a broken encoder and its paired decoder agree with each other while disagreeing with the contract.

The laboratory is a deterministic case study. Similar examples recur because the generator favors short groups and a small alphabet. A count of passing examples is a reproducibility statement about this corpus. It does not estimate defect prevalence or give a confidence interval for arbitrary upstream data. Inputs with Unicode keys and general JSON number spellings would require further specification and comparison.

# Reduce a failure and identify its cause

Consider the deliberate implementation that drops empty groups. Its output fails when the original list contains at least one empty group. Start with four groups, two empty and two containing values. Try deleting one entire group at a time in input order. Keep the first deletion that preserves the failure, then restart scanning. Each accepted deletion shortens the list, so the process terminates. When no deletion preserves the failure, the remaining record is locally minimal with respect to this move. In this example it contains exactly one empty group. Deleting that group removes the failure. A richer shrinker could also shrink keys and group members, but doing so would not improve the structural witness for this defect.

The minimal witness targets an invariant rather than the size of the original input. For an accidental trailing-field drop, the witness points to a split function that discards empty trailing fields. For an intentional transformation that removes empty groups, it exposes an incorrect losslessness claim. In contrast, a key with a separator or a number above the numeric limit are generator or ingestion boundary violations. Keep negative-input labels separate so the report can distinguish an invalid experiment from a real property violation.

In Lean, the abstract packet stores the count and a list of typed groups. The declaration `round_trip` reduces a successful check to the identity because the encoded count is the actual length. `count_mismatch` rejects any pair where those counts differ. The theorem `no_failure_without_empty` proceeds by induction on the group list. The empty list is unchanged. Its next group cannot be empty under the hypothesis and the remainder also contains no empty group, so dropping empties preserves both the head and the remainder. It follows that this model has no failing record with zero groups. The concrete `smallest_failure` example has one. The abstraction leaves Aeson, Gson, integer spelling and text splitting to the executed laboratory tests.

# Exercises

**Distinguish shapes.** Write the counted representations for no groups, one empty group and a pair whose first group is empty. Run the suite and locate the same observations in the evidence.

**Find the legal endpoints.** Predict whether the signed minimum, maximum and one above the maximum are accepted. Explain why a Python integer exceeding the boundary still cannot cross this pipeline.

**Reduce a loss.** Start from the four-group case. Apply the listed deletion moves while keeping failure. Show the smallest resulting counterexample and why another deletion makes it pass.

# Worked solutions

**Distinguish shapes.** The first encoded record has count zero and no group field. The second has count one and an empty field. The third has count two, an empty field and a field containing zero. The Python, Haskell and Scala programs all process those same three records. Lean declaration `empty_shapes` distinguishes the first two packets by count, and `preserves_middle` checks the last decoded structure.

**Find the legal endpoints.** The signed minimum and maximum survive exactly. The next integer exceeds the protocol range. Python's wider arithmetic is useful for representing the negative fixture and does not alter the shared domain. The Haskell decoder targets signed 32-bit integers and Scala checks the field before parsing its value. `signed_edges` checks each stated outcome. The suite accepts both endpoints inside one group and rejects the too-wide row in every implementation.

**Reduce a loss.** The trace removes the first nonempty group, then one of the empty groups while retaining the other, then the remaining nonempty group. The final group list contains an empty group and no number. Dropping it changes the count to zero. The empty outer list has no such discrepancy. Use `code/lab.py` to reproduce the trace and `smallest_failure` for the exact witnesses. The same wire cases provide evidence that every unmutated implementation distinguishes the two shapes.

# Ask what another generator would reveal

Does a generator weighted toward empty groups reveal failures that a uniform field-count generator misses under the same budget? Compare generators on held-out implementations with seeded field loss, order changes and boundary overflows. Reserve specific seeds for confirmation and compare both detection and the number of shrink steps. If the higher empty-group weight loses more ordering defects than it gains framing defects, the claim that it is uniformly better is refuted. Test that claim before choosing a generator for a real migration.

Run `bash code/check.sh` to compile the Haskell and Scala implementations, execute the Python reference and replay the corpus. The repository records the fixture inputs, actual versions, exact commands and original source. The chapter's methods follow the separation of generation and checking found in QuickCheck, using a small custom shared generator so the three languages receive identical inputs.
