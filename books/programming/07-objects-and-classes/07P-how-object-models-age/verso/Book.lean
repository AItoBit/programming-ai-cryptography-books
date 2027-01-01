import VersoManual
open Verso.Genre Manual

#doc (Manual) "How Object Models Age" =>
%%%
authors := ["AItoBit"]
%%%

# The upgrade that changes one cent

An application reads an integer quote from a small library. The original
class accepts two arguments, a number of cents and a percentage discount.
A library maintainer later changes the rounding rule. The old client still
runs and the method still returns an integer. The bill changes for some
inputs. A subsequent release asks the caller to provide a rounding policy.
The old client now fails for a different reason.

These changes motivate three separate questions. Can the old program be
parsed or compiled against the new library? Can an already built or loaded
client reach the expected method? When it does, are its results the same?
This book answers them with the same fixture and four library snapshots
in Ruby, Java, and PHP. You should know how a method takes arguments
and how integer division truncates a nonnegative value.

# State the contract before taking a diff

Inputs are whole cents between zero and one million, inclusive, and a
whole discount percentage between zero and 100, inclusive. A quote
returns integer cents. The project deliberately does not perform currency
conversion, parse locale-specific amounts, or represent a real pricing
service. Negative amounts and out-of-range percentages are tested
as domain errors. The entry-point fixtures supply plain decimal argument
strings. The Ruby library explicitly verifies that its arguments are
integers. Java and the strict PHP calls use integral signatures.

Let the scaled amount be cents times the remaining percentage, which
is 100 minus the discount. We divide by 100. Version 1 rounds down by
ordinary nonnegative integer division. Version 2 instead adds 99 before
division, rounding up. Consider 199 cents at a 25 percent discount.
The scaled amount is 14,925. Its quotient is 149 and its remainder is 25.
The two releases return 149 and 150. At 200 cents and the same percentage,
the result is 150 in both. The second case is an important negative
control for a test claiming that the rounding change always changes
a result.

The native intermediate can fit in a signed 32-bit integer. The base
scaled amount is at most 100,000,000. The upward-rounded intermediate
is at most 100,000,099. This invariant justifies the Java arithmetic
even though Ruby integers can grow and the tested PHP build uses a
different native integer width. Constant-time arithmetic here refers to
a fixed-width machine model and the documented bounded domain.

# Four snapshots of a small API

The directory called v1 contains the original two-argument quotation
class. The same class name and method signature exist in v2, with
just the rounding body changed. This isolates observable behavior from
signature compatibility.

Version 3 replaces the two-argument entry point with one that requires
the rounding policy as a third argument. Its value is either floor or
ceil. The new caller must say which meaning it wants. Passing an
unrecognized value returns a domain error at the command client.
Dropping the previous entry point is an API change even when a caller
never relied on its numerical rounding behavior.

The bridge is a fourth snapshot. In Java it retains the two-argument
method and delegates to the explicit three-argument method with the
old floor policy. Ruby and PHP can preserve the old call shape by
assigning a default policy to the third argument. The explicit new
operation is still available in all three languages. The bridge is
designed against v1's contract. It intentionally gives the old result
even on inputs for which v2 returned a different one.

One should not assess a release's compatibility solely by whether a
new client works. New-client tests exercise the new entry point.
The bridge also runs the unchanged legacy client and repeats all
legacy cases, including the original invalid inputs.

# Test source, linkage and behavior separately

Java has two distinct checks. The compatibility runner compiles the old
source against each snapshot. Separately, it compiles the old client once
against v1, then executes that client with each library snapshot on the
classpath. The bytecode references a particular class, method name and
descriptor. Removing the two-argument method leaves the precompiled
client pointing to an absent descriptor under v3. Recompilation against
the new library rejects the call at compile time. Executing the older
binary produces a NoSuchMethodError. Preserving the overload in the bridge
restores both tests.

The Ruby and PHP checks report grammar acceptance separately. The old
source can still be parsed, including the same two-argument call expression.
On v3, evaluation dispatches to a function whose arity now requires a third
argument. The old Ruby process reports ArgumentError and the old PHP
process reports ArgumentCountError. A successful syntax check has therefore
satisfied only the grammar gate. It provides no evidence that the call
boundary is still honored. The lack of a Java-style descriptor test in
the dynamic cases is recorded rather than mapped to an invented binary
compatibility outcome.

Version 2 illustrates a surviving call with a changed result in every
language. The same argument list still reaches the named method and
passes its bounds checks, but two of the seven valid fixture rows
change when their scaled amounts are not divisible by 100. None of the
four invalid result rows change. A single aggregate count of successful
test execution would hide both of these useful distinctions.

# The mathematical result and its limits

For any natural scaled amount, write it as 100 times q plus r with
zero at most r and r below 100. Downward rounding returns q. For
r equal to zero, adding 99 does not reach the next multiple and
upward rounding returns q as well. When r is positive, adding 99
moves the residual into the range from 100 to 198. Exactly one
additional unit is returned. [`ApiEvolution.adjacentValues`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L14),
[`ApiEvolution.exactAgreement`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L19) and [`ApiEvolution.remainderChanges`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L24)
formalize this argument over all natural scaled amounts, not just the
fixtures. [`ApiEvolution.fitsSigned32`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L29) proves the relevant native
arithmetic bound under the stated maximum amount.

[`ApiEvolution.legacyQuote`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L58) represents three forms of observable
outcome, a returned amount, a domain error or an absent call shape.
[`ApiEvolution.bridgePreservesLegacy`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L70) follows because v1 and the bridge
evaluate the same old-call branch on any input in this abstract model.
[`ApiEvolution.bridgePreservesExplicit`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L72) gives the analogous equality
between the bridge and v3 for explicit policies. These are
mathematical equalities of library observations. The file-level test
establishes that the classpath or script selects the intended executable
snapshot, a separate step not contained in the theorems.

# A reproducible experiment

The data file contains seven valid cases and four invalid cases
with handwritten results. A Python reference computes quotient and
remainder separately and checks the entire fixture before any
language comparison. The runner compiles each Java library into its
own directory, never mixing class files. It keeps the old v1 client
and the new v3 client in separate output directories. Ruby and PHP
load each library into its own process, preventing a previous library's
definition from masking a new one. Each invocation is deterministic.
A negative check also exercises an unrecognized policy on both
three-argument snapshots.

The main outcome is a matrix of 12 legacy combinations. Across legacy
and explicit calls, the executable runner checked 237 result assertions
and verified the three expected call or linkage diagnostics. All versions
published with this volume ran on the same x86-64 Linux environment.
Java runs used OpenJDK 21.0.13.1 and the 25.0.5.1 compiler with release
target 21. Ruby was 3.3.14, and PHP was 8.4.29 with INI loading disabled.
The raw matrix, observations and version strings appear under
`data/observed`. The experiment does not estimate how often library
upgrades regress in practice. Its corpus is a predetermined teaching
fixture whose outcomes are exact.

For constants and argument shapes in this lab, each quote has constant
work. The test runner does work proportional to the number of independent
language, release and case combinations, plus Java build startup.
It saves every individual result. Process startup, runtime warmup and
compiler performance are outside the claim being tested, so no timing
is used to classify compatibility.

# Laboratories and worked solutions

## Exercise 1 · Find a behavior regression that compiles

What do the old clients print for 199 cents and 25 percent under v1 and
v2? Explain why a case of 200 cents is necessary as a second check.

**Hint.** Ask whether the scaled amount is a multiple of 100.

**Solution.** Quotient and remainder are 149 and 25 in the first case,
so the second library prints 150 while the first prints 149. The second
case has no remainder, and both print 150. Each old program accepts
both examples and the Java client still links against the unchanged
descriptor. The runner checks the two exact rows in three languages,
and [`ApiEvolution.exerciseRounding`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L75) proves the worked examples.

## Exercise 2 · Distinguish the failure layers

Run the v1 client against v3 without adding a policy. Before doing so,
predict what a syntax check, source rebuild and execution will show
on each toolchain.

**Solution.** Java rejects a source rebuild and the existing binary
fails to link the old method. Ruby and PHP pass their syntax checks,
then fail at the two-argument call. The absence of the old call shape
is [`ApiEvolution.exerciseRequiredPolicy`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L80). The different diagnostics
are actual native runs. The runner preserves their names rather than
inferring Java linkage or arity errors from the mathematical model.

## Exercise 3 · Preserve the old behavior with an explicit new choice

Implement the bridge and validate it on both the old client and the
new client. Include the maximum permitted amount, invalid inputs,
and a policy named nearest. State which prior rounding rule the
bridge chooses for old calls.

**Solution.** The old two-argument class call uses floor. The Java
overload delegates to the three-argument operation, and the scripts
supply a default. The explicit new client can ask for either policy.
One million cents at zero discount remains one million. A negative
amount or a percentage above 100 is a domain error. Nearest is
outside the configured policies and is also rejected. The complete
implementations in `code/java/bridge`, `code/ruby/bridge`, and
`code/php/bridge` are exercised by the same verifier. The Lean
statements [`ApiEvolution.bridgePreservesLegacy`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L70),
[`ApiEvolution.bridgePreservesExplicit`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L72) and
[`ApiEvolution.exerciseBoundaries`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07P-how-object-models-age/lean/Evolution.lean#L82) check the standard observations
and their numeric bounds.

```
bash code/check.sh /tmp/07p-results
cd lean && lake build
```

# From an example to a falsifiable study

For a collection of real release pairs, does a frozen consumer corpus
find behavioral changes missed by a source-only compatibility check?
Preserve exact consumer revisions, define externally observable results,
and stratify releases by whether their signatures changed. Record
consumer build failure, call failure, and differences after successful
calls as separate outcomes. If the source-only indicator predicts
every observed regression in the chosen cohort, the proposed additional
coverage is unsupported there. Selection bias is a threat. A cohort
that only includes consumers already exercising stable behavior cannot
support a general statement about undocumented contracts.

# References

[Java Language Specification, Java SE 21, Binary Compatibility](https://docs.oracle.com/javase/specs/jls/se21/html/jls-13.html)
defines how changing a method signature affects pre-existing binaries.

[Ruby 3.3 method syntax](https://docs.ruby-lang.org/en/3.3/syntax/methods_rdoc.html)
describes positional and optional arguments. The PHP manuals for
[function arguments](https://www.php.net/manual/en/functions.arguments.php)
and [ArgumentCountError](https://www.php.net/manual/en/class.argumentcounterror.php)
describe default arguments and the observed failure category.

[Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html)
ties compatibility to a declared public API. The v1, v2 and v3 labels
in this lab are scenario names. Their behavior is established by the
source snapshots and consumer tests.
