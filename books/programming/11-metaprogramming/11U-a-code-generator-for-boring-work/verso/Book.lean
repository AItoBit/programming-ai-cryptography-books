import VersoManual
open Verso.Genre Manual
#doc (Manual) "A Code Generator for Boring Work" =>
%%%
authors := ["AItoBit"]
%%%

# Put the field order in one place

A new contact contains a name, a priority, and an address.
Two services agree on these fields, but their handwritten
encoders disagree about whether the town comes before the
postal code. The error is easy to introduce and hard to spot
when both happen to be short text. Put the order in a schema,
and make the generator responsible for producing executable
code in both Python and Lua.

You will design a small record schema, generate encoders and
decoders, and compare byte output across two clean builds.
The prerequisites are records, strings, byte arrays and a
basic command line. You will also prove the length-framing
round trip in Lean and test the broader wire contract in
the assigned languages.

# Declare a small, bounded language

Each schema line starts with a record name and then lists
fields in wire order, along with their types. The primitive
types are text and nat. A field may reference a record declared
on an earlier line. For example, Address contains a town and
a postal code, and Contact contains a name, a level and an
Address. Earlier-only references guarantee an acyclic
dependency order. Generation therefore needs one pass over
validated declarations after parsing. The validator also
bounds declaration count, fields, depth and expanded leaves.

The generator refuses duplicate names and fields, unrecognized
types, forward references, and malformed identifiers.
This validation means that generated identifiers come from
a narrow alphabet. Field values are data at runtime. The
generator uses fixed code templates and inserts only validated
identifiers, ordered declarations and field-key literals. It
does not execute or interpolate arbitrary schema expressions.
A strict set of keys also distinguishes an omitted field from
a deliberate empty text value.

This format has no on-wire field labels or schema identifier.
It is suitable for two parties that choose the same schema
out of band. A field reordering changes wire interpretation.
An optional field or an extensible public protocol would
require version negotiation or a representation with field
identity. Do not assume that successful parsing under one
schema authenticates the schema that wrote the record.

# Frame bytes, not characters

Every scalar becomes a frame. Write its canonical decimal byte
length, a colon, that many bytes, and a comma. Nested records
are represented by recursively concatenating their leaf
frames in declaration order. A text leaf uses strict UTF-8.
A natural leaf contains its canonical ASCII decimal form,
with no leading zeros unless the value is zero. The accepted
naturals run from zero through 2147483647. Each scalar payload
is limited to 4096 bytes. The expanded schema bound limits
input length and recursion depth.

Consider a contact with empty name, priority one, town é
and postal value zero. The first field is the empty frame
zero colon comma. The second is length one, payload one.
A composed é takes two UTF-8 bytes although it is one
Unicode scalar value. The town frame must say length two.
The final field is length one and reads zero. A punctuation
character inside the name cannot end the field because the
decoder follows the length rather than searching for a
delimiter within the payload.

The decoder looks for a length colon within a bounded prefix,
checks that the decimal itself is canonical and in range,
then takes exactly that number of bytes. It checks a comma at
the computed position and advances past it. A missing
terminator, incorrect byte count, noncanonical numeral or
malformed UTF-8 is an error. After all declared fields, reject
trailing bytes. An empty record type is not part of this example,
though a text leaf may have length zero.

# Generate straight-line field code

The Python generator emits one encoder and one cursor reader
for each declaration in each language. The encoder validates
the key set and calls the appropriate primitive or earlier
record encoder for each field. The cursor reader reads the
same sequence into a fresh dictionary or table and threads
the new offset into the next call. The top-level decoder
checks the final cursor. The two small handwritten wire
libraries own framing and UTF-8, and the generated readers
own the order of fields.

For a scalar, reading and writing time is linear in the
byte length. With a fixed schema and bounded depth,
serializing a record is linear in the field data, including
the copies when joining a nested record's byte sequences.
With varying expanded schema depth the concatenation cost
can grow by a factor of that depth. The decoder copies
individual bounded scalar payloads and does not decode the
same cursor region repeatedly. The bytes and decoded record
occupy storage proportional to their sizes. The schema
limits avoid exponential expansions on realistic input.

Compare both generated source trees after clean invocations.
A source timestamp, absolute output path or unordered field
iteration would make this comparison fail. The generator
walks the explicit insertion order of the validated lines
and fields, emits ASCII source and writes no timestamps.
The test compares artifacts rather than relying on a claim
of deterministic generation.

# Prove the cursor lemma in Lean

The mathematical frame represents the length by one natural
number at its head. In native code that natural number is
expressed by ASCII digits and a colon, and the frame also
requires a terminating comma. The theorem
`readAppend` says that reading exactly the number of symbols
in a payload from its concatenation with a suffix returns
that payload and the original suffix. Prove it by induction
on the payload. Reading zero symbols returns the whole
suffix unchanged. A nonempty payload supplies one symbol to
the header reader and reduces both the demand and the
available payload. Apply the induction hypothesis to the
remaining payload and the same suffix.

From this result, `frameRoundtrip` establishes that a
written frame decodes exactly and preserves untouched data.
`pairRoundtrip` applies the argument twice. It is the
cursor-composition principle needed for nested record leaves.
The proof does not formalize decimal parsing, Unicode
normalization, source generator correctness or either native
runtime. The cross-language tests check the selected wire
implementation, including UTF-8 byte counts and invalid
inputs. Neither runtime normalizes text during this lab.

# Compare bytes and types independently

```
bash code/check.sh
(cd lean && lake build)
```

The batch includes 128 nested records. Both implementations
decode the values they produce and the fixtures compare each
field. Python also constructs a simple independent reference
by framing each literal leaf in declared order. Compare
all emitted bytes with Lua, using hex rows to keep embedded
zeros visible. The fixture includes empty text, punctuation,
non-ASCII text and null bytes, numeric extremes and repeated
record shapes. Check a payload of exactly 4096 bytes and
reject the next length.

The conformance controls exercise a missing terminator,
added trailing bytes, leading zeros in both length and
natural payload, an out-of-range natural and invalid UTF-8.
They also check an extra key and a Boolean in a natural
field. Generator tests reject recursion, duplicate keys and
invalid field names. The expected check is exact, so byte
order matters. This finite corpus shows agreement with the
reference for the tested shapes, with no inference about
unbounded input or cross-version compatibility.

# Exercises with runnable solutions

## Preserve an empty leaf

Encode an empty town. The framed text has byte length zero,
and its decode returns the same text before the next field.
The empty case of the induction is witnessed by
`exerciseEmpty`. Run the native corpus with even indexes
and inspect the empty-town frames. The JSON-style temptation
to omit an empty value would make the next field occupy the
wrong position in this format.

## Refuse a shortened input

Delete the last comma from a valid encoded Contact.
Both decoders reject the field whose terminator is missing.
In the mathematical model the analogous insufficient-symbol
case is `exerciseTruncated`. Removing the exact punctuator
is checked in native code. Fixing the final comma by
blindly appending data would mask a different loss of
payload and is outside the decoder contract.

## Compose two readers with a suffix

Read a two-byte payload and then a single-byte natural
payload with an unrelated byte still held in reserve.
`exerciseNested` proves that the two frame readers
return the two payloads and leave the reserve untouched.
The generated nested reader uses the same cursor discipline.
The top-level entry point would reject that reserve as
trailing input. Test the difference between a nested reader
which must preserve its suffix and a root decoder which
must consume it.

# A hypothesis about protocol changes

Can a version prefix let an old reader reject an incompatible
schema without rejecting records whose interpretation stayed
the same? Construct pairs of schemas that append a field,
rename a local key, and reorder existing fields. Compare a
strict version check with an evolution rule that is validated
against the expanded layout. An old reader that accepts and
misinterprets one of the reordered frames refutes a proposed
compatibility rule. Use generated mutations as well as
ordinary round trips, since matching readers and writers
can easily agree on the same bug.

# Primary references

The [Python Unicode HOWTO](https://docs.python.org/3.12/howto/unicode.html)
explains Unicode text and encoding to bytes. The
[Lua 5.4 reference manual](https://www.lua.org/manual/5.4/manual.html)
describes byte strings, integer values and its UTF-8
validation functions. The [Lua source archive](https://www.lua.org/ftp/)
supplies the pinned 5.4.8 release. The framed layout here
uses byte lengths and explicit terminators and defines
its own bounded schema rules.
