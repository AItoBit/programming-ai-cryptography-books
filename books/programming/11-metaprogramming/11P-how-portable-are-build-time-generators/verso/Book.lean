import VersoManual
open Verso.Genre Manual
#doc (Manual) "How Portable Are Build-Time Generators?" =>
%%%
authors := ["AItoBit"]
%%%

# Port the contract before porting the syntax

A build-time generator can look elegant in its first
language and unwieldy in its second. A more useful comparison
starts with a stable question. Can three compile-time
systems consume the same declaration, produce interoperable
serializers, and reject the same invalid declaration?
Then ask what their measured build times actually include.

This book builds a bounded serializer with a Nim macro,
a Crystal macro and D compile-time function evaluation
with a string mixin. You should know fixed-width integers,
strings, functions and basic compiler invocation. The
experiment fixes the wire format before comparing source
generation or build behavior.

# A deliberately small contract

Each input record contains an unsigned identifier from zero
through 65535 and an ASCII label at most 16 bytes long.
The identifier contributes two bytes, most significant
first. A label contributes one length byte and the actual
ASCII payload. The declaration has two accepted orders,
identifier then label or label then identifier. These
are two distinct layouts. No compatibility is implied if a
receiver uses the other order. A rejected layout is a
compile-time error. An invalid record value is a runtime
error before its wire representation is returned.

For identifier 256, the two identifier bytes are one and
zero. For label A, the label bytes are one and 65. Under
identifier-first layout the combined output in decimal is
one, zero, one, 65. Label-first yields one, 65, one, zero.
Each message is four bytes. This example matters because
equal length says nothing about field order or meaning.
Hex output in the laboratory is an observation format,
not the serialization format.

# Compare three mechanisms on the same declaration

The Nim implementation accepts a static schema string in
a macro. It selects the sequence of runtime field calls
and parses a fixed generated procedure into syntax. The
schema is compared with a closed vocabulary before any
source is generated. This tiny version cannot accept
arbitrary source fragments from a declaration. The
procedures operating on integer and label values remain
ordinary typed Nim code.

Crystal accepts the same literal as a macro argument.
Compile-time conditions choose one of two typed function
bodies. Unsupported input raises a message during
expansion. The two bodies share the primitive functions
for identifier and label encoding. This implementation
specializes by selecting a source template rather than
constructing a general-purpose syntax tree.

In D a pure function evaluated at compile time maps the
supported declaration to function source. A static
assertion rejects an empty selection, and a mixin
installs a valid definition. Runtime functions still check
inputs because compile-time selection of a schema cannot
prove that all future record values fit. The sources and
failure excerpts show precisely where each tool reports
the rejected declaration.

For a larger schema, the conceptual work is one emission
per field, followed by compiler processing of the result.
Serializing a record does a fixed amount of integer work
and linear work in label bytes. Allocation and copies in
the small runtime libraries depend on their string
representations. The experiment does not bound compilation
time of general macros or compile-time programs.

# Test the compiled products

```
bash code/check.sh
(cd lean && lake build)
```

Both layouts are built and executed in every language.
The oracle uses byte arithmetic to construct the identifier
and ASCII label, then combines them in the declared order.
It verifies the complete hexadecimal row for five numeric
boundary values and four labels, including empty text and
punctuation. Every resulting binary also checks rejection
for a negative identifier, an overflowing identifier, a
17-byte label and non-ASCII text. Comparing complete bytes
catches bugs that a length-only check would miss.

For diagnostics, submit one declaration with an unsupported
integer type and one that repeats the identifier. Each tool
must return failure and report the schema error. Archive the
standard streams from that actual compiler invocation.
The lab's message is intentionally generic and therefore
localizes both failures to an unsupported declaration
rather than precisely naming the offending token. That
limitation motivates the next generation of diagnostic tests.

# Time real builds under a stated protocol

For each compiler and layout, make three fresh working
directories. Measure the build from process launch until it
returns. After a successful clean build, edit a caller marker
from zero to one and rebuild inside the same directory.
Check the marker in the executable so a stale binary cannot
count as an incremental success. Rotate tool order across
repetitions. Record 36 elapsed measurements. The wall-clock
window includes compiler startup, compiler-selected code
generation, underlying compilation and linking. Program
execution and verifying the output happen outside the measured
build window.

The harness preserves the configured Nim and Crystal cache
locations within a pair and leaves the build environment in
place for D. An edit measurement is the cost of that warm
rebuild. The protocol does not prove which internal phases
were skipped. A layer that always recompiles can look faster
on a tiny unit than a more elaborate incremental system.
Likewise a promise about cache reuse requires counters or
phase traces outside this fixture.

Compare minimum, median and maximum separately for each
layout and edit condition. The compiler binaries use different
default optimization and linking pipelines. The times describe
complete tool configurations on this runner, not the relative
speed of three isolated macro evaluators. Three pairs
do not establish a population confidence interval. Report
the profiled environment and avoid extrapolating to large
applications or machines with different caches.

# Explain what is proved

In Lean, the identifier is split into its base-256
quotient and remainder. The theorem `recombine` follows
from the quotient-and-remainder identity. It is valid for
every natural, while an unsigned two-byte representation
has the additional range restriction. `sameWidth` proves
that concatenating the same two sections in either order
preserves length. It does not equate byte contents.
The explicit fixtures `exerciseBigEndian`, `exerciseLabel`
and `exerciseOrdering` fix the representative cases.
The model does not formalize macro facilities, linker decisions
or measured build times. Correct native data and diagnostic
rejection are independently checked by execution.

# Exercises and solutions

## Split a boundary identifier

For 256, division by 256 yields one and the remainder is zero.
The result is one then zero, checked by `exerciseBigEndian`.
Read the native rows for this identifier. If the order were
reversed, an implementation interpreting big-endian bytes
would recover one rather than 256. The oracle checks bytes
so it rejects that mistake.

## Compare equal lengths with different layout

Encode identifier 256 with label A. The two expected lists
are computed by `exerciseOrdering`, and `sameWidth` proves
their equal size. The executable fixture uses both layouts.
Inspect the archive and explain why comparing hashes of known
layouts is useful while comparing length alone cannot
identify a swapped field.

## Force build-time disagreement

Change the declaration to use an unknown type. The compile
must fail before there is an executable. Compare with a valid
schema and a runtime value above 65535. That second case
compiles, but the runtime field guard rejects the value. The
complete driver exercises both layers and archives the compiler
diagnostics. The arithmetic model requires a bounded
identifier for a native two-byte field; it does not turn an
invalid source string into a term.

# A question about incremental work

Does the build-time schema translation stay cached after
a caller-only edit, and what happens after a schema edit?
Tag macro execution or instrument dependency boundaries
without changing the workload being compared. Pair no-edit,
caller-edit and schema-edit runs in controlled cache states.
A slower caller rebuild can reflect startup and linking
even when macro evaluation is immediate. A phase trace
showing repeated generator evaluation on a claimed cached
case would refute that claim. The published timings give a
reproducible starting comparison, without assigning causality
to unobserved compiler phases.

# Primary references

The [Nim macro manual](https://nim-lang.org/docs/manual.html#macros)
describes typed and untyped arguments and generated syntax.
The [Crystal macro reference](https://crystal-lang.org/reference/1.12/syntax_and_semantics/macros/index.html)
documents compile-time macro forms. The
[D specification on compile-time interpretation](https://dlang.org/spec/function.html#interpretation)
defines CTFE. Exact compiler releases and raw failure output
are recorded with the experiment.
