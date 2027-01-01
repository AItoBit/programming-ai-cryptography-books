import VersoManual
open Verso.Genre Manual
#doc (Manual) "Can a Generator Explain Its Own Output?" =>
%%%
authors := ["AItoBit"]
%%%

# The error is in a file nobody edited

A user inserts a comment above a macro invocation and then sees
an error in generated code. An offset recorded before the edit
might still point to a line containing text, but to the wrong
token. With several enclosing expansions, pointing only at the
outermost call may also be unhelpful. The generator needs to
carry source coordinates at the time it copies the token.

In this book you will build the same small expander in Rust and
TypeScript. You should know byte offsets, recursion and
half-open intervals. The case study measures diagnostic
precision as nested wrappers grow and after a multibyte edit.
The source map is an explicit model for the lab's macro
language. Neither implementation calls the other language's
compiler to obtain diagnostic spans.

# Define precisely what can be mapped

The input has an optional leading hash comment ending in a
newline, followed by a nested expression. A unary wrapper
starts with W and an opening bracket and emits wrap around
its expanded child. A duplicating wrapper starts with D and
emits dup with two separately generated copies of that child.
A leaf is a nonempty ASCII identifier. The maximum depth is
16 and at most two wrappers may duplicate. The parser expects
matching closing brackets and valid UTF-8 for the whole input.
An intentionally invalid semantic leaf named ERROR triggers
a diagnostic once for each emitted copy. Other leaves simply
expand. Grammar errors terminate before any map is returned.

Use half-open intervals measured in UTF-8 bytes from the
start of each file. Every copy segment carries its generated
interval, its exact original leaf interval and the depth.
Every inserted wrapper piece carries its generated interval
and the entire source invocation that caused it. These two
origins mean different things. A prefix inserted by expansion
has an invocation explanation but no identical input substring.
The full wrapper chain is also recorded in outer-to-inner
order. This is a span format for one input file and not a
standard source-map interoperability implementation.

# Walk a nested expansion

Consider the source formed by one unary wrapper outside a
duplicating wrapper around ERROR. Output contains two different
generated leaf positions. Each refers to the same original
half-open interval. A printed map that stores just one
generated position per original span would lose one occurrence.
The expander instead appends one row for every emitted piece.
When looking up an error, choose the generated segment that
contains the error. Its role tells you whether byte-for-byte
projection is meaningful.

Let a copied span start at byte s in source and at byte g
in the generated text. A diagnostic offset g plus k within
that segment maps to s plus k. For a five-byte leaf, k can
run from zero through four. A point at the ending boundary
belongs to a following segment, not this one. If an edit
inserts Unicode text into the comment, the source start
changes by the number of inserted bytes. The expanded program
does not change, so the generated interval can stay fixed.

Rust indexes bytes in a validated string and slices only at
ASCII boundary positions selected by its grammar. TypeScript
uses Node buffers for the input position accounting. A
JavaScript string index counts UTF-16 code units and cannot
be used directly with this specification's byte offsets.
The generated fragments are ASCII, yet the TypeScript
implementation still uses byte length to calculate their
positions. The UTF-8 comment deliberately distinguishes the
two coordinate systems.

# Explain the expected cost and the scope of the proof

Parsing visits one nested wrapper per level and consumes the
identifier. In the Rust emitter, append fragments to a
growing string. There is one constant-sized map row per
fragment and one wrapper-start entry per input level. For a
chain with d duplicating wrappers, up to two to the power d
copies of a leaf exist. The restriction to two duplicators
keeps the output expansion bounded by a small multiple of
the depth and leaf length. Removing the restriction would
make some inputs exponentially costly to emit.

The TypeScript prototype recomputes byte length on the
accumulated output at each append. Worst-case scanning effort
can therefore be quadratic in generated text length. A
running byte counter would avoid that cost. For the lab
this slower path keeps the coordinate contract explicit.
Neither implementation measures runtime overhead or
production compiler scalability.

Lean's `copiedOffset` proves the byte-offset arithmetic
using natural addition and subtraction. `withinCopy`
needs the hypothesis that the relative offset is strictly
below the width. `editedPrefix` adds an input prefix
displacement, and `duplicateOrigin` proves equal origins
for the same relative point in two copies. These theorems
concern valid affine copy regions. Parsing UTF-8, constructing
all regions without gaps, and attributing compiler-generated
syntax are responsibilities of the executable test.

# Test precision under edits

```
bash code/check.sh
(cd lean && lake build)
```

Build the Rust executable and compile the TypeScript source.
Generate cases with depth zero, one, two, four, eight,
12 and 16. Compare unary-only chains and chains with a
duplicating midpoint. Each case has an original and a
multibyte-edited prefix. Compare the two engines' emitted
text, expansion trace, map rows and diagnostics. Then use
raw source bytes to check leaf boundaries independently.
The verifier also checks that all output rows occupy
nonoverlapping consecutive intervals, that duplicated
fragments retain both generated positions, and that a valid
leaf does not generate a semantic diagnostic.

Measure precision with an exact-copy baseline and a
coarse map that points at the outer invocation. Count
unrelated source bytes in the quoted interval, namely its
width minus the leaf width. The coarse number rises with
nested wrappers. Copied provenance contributes zero extra
bytes on these cases. The CSV stores actual computed intervals
and coarse excess bytes instead of using an impression of
highlight quality. Both implementations also reject bad
brackets, over-depth chains, excessive duplication, malformed
identifiers and invalid UTF-8 before output.

This controlled shape family is not a random sample of
real macro expansions. Edits that change the leaf, reorder
source tokens or combine multiple inputs may require richer
origins and a policy for partially generated diagnostics.
No claim about Rust's procedural macro spans or a complete
TypeScript transformer follows from agreement on this DSL.

# Exercises and solutions

## Track two generated copies

Start at source byte nine and put copies at generated bytes
seven and 19. The point at relative offset three should
map to byte 12 in both copies. The statement
`exerciseDuplicate` computes both values. Observe the two
diagnostic rows in the duplicating native fixtures.

## Shift only the input comment

Insert five bytes in a leading comment. A source occurrence
formerly above that edit is outside this exercise; for the
leaf after the comment, the new source position increases by
five. The expanded text is unchanged. `exerciseEdit` and
`editedPrefix` give the numeric example and general rule.
Use the raw fixtures to confirm offsets are byte counts, not
JavaScript character counts.

## Detect a missing boundary

Remove one closing bracket. The parser must reject the source
rather than guessing an invocation width. The native
malformed fixtures test this in both implementations. The
proof `withinCopy` explains the importance of a valid
half-open interval once parsing succeeds. It cannot justify
a map row for a malformed invocation.

# A question for richer origins

Could a source map retain enough provenance to highlight an
error after a generator concatenates parts from two separate
inputs? Compare a single-span fallback with a policy that
retains a structured set of spans and identifies generated
punctuation as having no copied bytes. Apply input edits
separately to each contributor and check projected offsets
against the edited raw sources. A precise-looking highlight
from the wrong contributor would refute the proposed
mapping policy. Evaluation should report interval coverage,
misattribution and storage cost separately.

# Primary references

[ECMA-426 source map specification](https://tc39.es/ecma426/)
defines a production interchange format with its own
coordinate rules. The [Rust procedural macro reference](https://doc.rust-lang.org/reference/procedural-macros.html)
discusses macro tokens and spans. The
[TypeScript compiler API guide](https://github.com/microsoft/TypeScript/wiki/Using-the-Compiler-API)
describes syntax tools for native compiler integration.
This lab deliberately uses an explicit byte-coordinate model.
