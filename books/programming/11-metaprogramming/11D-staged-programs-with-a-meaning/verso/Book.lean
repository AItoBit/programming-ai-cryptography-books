import VersoManual
open Verso.Genre Manual
#doc (Manual) "Staged Programs With a Meaning" =>
%%%
authors := ["AItoBit"]
%%%

# One polynomial, many inputs

Suppose the coefficients of a calibration curve arrive once at
startup and the program evaluates the curve at thousands of
input values. A direct evaluator walks the coefficient list
at every call. If the coefficients are already known when the
program prepares the evaluator, it can turn the list into
an expression with literal coefficients. Whether that expression
is faster is a separate experiment. The first concern is
whether it computes the intended value.

You will specialize a polynomial in BER MetaOCaml, run the
resulting code, check its meaning in Lean, and measure the size
of emitted programs by degree. You need recursion, simple
polynomials and basic OCaml pattern matching. The proofs use
induction over the coefficient list. No machine timing claim
is needed to interpret the measurements.

# Make the coefficient order explicit

Use a list in ascending degree order. The list containing two,
three, four denotes two plus three times x plus four times x
squared. Horner's rule evaluates it as two plus x times the
value of the rest of the list. The empty list is the zero
polynomial. It is not assigned a nonnegative degree. A list
that ends in zero need not be in normalized form. The size
theorem refers to list length. In the degree study the last
coefficient is nonzero, so length and degree correspond.

For an independent reference, multiply a running power by x
after each coefficient and add coefficient times power to a
running sum. This reference uses a different order of
operations from Horner's rule. With unbounded naturals,
distributivity proves that expanding the nested Horner
expression yields exactly the sum of monomials. For the
selected machine input domain all arithmetic fits, so both
methods can act as differential checks on the specialized
program.

# Separate known coefficients from the runtime input

In MetaOCaml, a bracket constructs code for later
evaluation. Inside the bracket, an escape splices code
already constructed at the current stage. Traverse the
coefficient list now, where it is available. At each
position create an addition node combining the known
coefficient with the product of the unknown argument and
the generated suffix. A dangling splice would be a scope
error. Construct the argument expression under the bracket
that binds the runtime lambda parameter and pass that
expression to the generator.

The result is a typed code value for an integer function.
The program runs it with Runcode, then prints the closed
code as an ordinary OCaml expression and writes it to module
files. A separate inspector compiles all such degree modules
for bytecode and links a representative module directly.
This checks that the archived output is executable as well
as that the staged runtime produced the expected arithmetic.
The generated source files still use integer operations,
so no arbitrary precision claim follows from their type.

# Prove the specialization law

The Lean datatype Expr represents a literal, the argument,
addition or multiplication. Its evaluator takes a natural
argument and computes the expression. The definition
generate recursively emits the same four-case grammar
used by the book's staged expression. The theorem
`specializeExact` states that evaluating the generated
expression equals Horner's rule for all coefficient lists
and natural arguments.

In the base case, the generator issues a zero literal and
Horner returns zero. For a nonempty list, the evaluator of
the generated expression computes the head coefficient,
then adds the runtime argument times the evaluation of the
generated tail. The induction hypothesis identifies that
tail evaluation with the recursive Horner call. Substitution
leaves the exact defining equation of Horner. The proof does
not assume an optimized compiler, a bounded word size, or
positive coefficients.

The bridge to MetaOCaml is deliberately auditable. Compare the
emission branch and the evaluator of the Lean AST. Both use
one literal coefficient, one argument and one generated suffix
per step. Then compare actual generated functions with the
direct evaluator and independent power reference. This is
finite evidence of correspondence, separate from a kernel
proof of the entire staged OCaml implementation. If the
native arithmetic overflows, the natural-number theorem
cannot justify its value.

# Count what is emitted

The size model counts each literal, argument, addition and
multiplication as one node. The empty body has size one.
Each additional coefficient adds four body nodes, and the
generated tail is used once. The Lean theorem `linearSize`
states that body size is one plus four times coefficient
count. For a normalized degree d, there are d plus one
coefficients. The counted body excludes the outer lambda
and module wrapper. Construction and evaluation are linear
in coefficient count in this unoptimized model. A very long
list can also encounter practical stack or compiler limits.

The actual generated source bytes and bytecode object bytes
are separate quantities. Printed names, formatting, module
headers, compiler metadata and constant encodings affect them.
Measuring bytes by degree tests whether the model is a
useful predictor of this particular compiler artifact, not
whether every implementation has the same constant slope.
Do not equate object bytes with executing instruction count.

```
bash code/check.sh
(cd lean && lake build)
```

Degrees zero through 16 are normalized construction cases;
evaluate each at the four integers zero through three. The
empty case adds four checks. Verify a quadratic example and
an all-zero input separately. The inspector stores the
printed programs and CSV of sizes. These data are deterministic
compiler artifacts, not runtime timing samples. The claim
depends on BER N153 and the pinned model. Another compiler
may print different identifiers or optimize away zero terms.

# Exercises and solutions

## Evaluate the quadratic

Use two, three, four at x equal to five. The nested computation
is two plus five times the sum of three and five times four,
which is 117. `exerciseQuadratic` checks the Lean AST. The
MetaOCaml fixture verifies the staged function at the same
argument and also checks the independent powers computation.

## Explain the empty base case

Generate the empty list and evaluate at any input. The entire
body is one literal and returns zero. `exerciseEmpty`
computes a concrete case and `specializeExact` gives the
general result. Observe the archived empty module. It is
distinct from a degree-zero polynomial with coefficient one,
which the separately linked bytecode module verifies.

## Compare two notions of size

The unoptimized body for three coefficients contains 13 AST
nodes by `exerciseSize`. Find the corresponding degree-two
row in the byte-size table and compare its source and object
columns. They include representation overhead, so neither
number has to be 13 or grow by four bytes per additional
coefficient. The measured file exists independently of
the Lean calculation.

# A falsifiable follow-up

Can eliminating the redundant terminal multiply by zero
reduce bytecode size without changing any applied value?
Prove a second generator's equality against Horner, and
compare it with the current generator across the same degree
classes under identical module naming and compiler options.
The effect could disappear because the compiler already
simplifies the expression. A zero difference on the
controlled corpus would refute the prediction of a bytecode
size gain there. Timing a deployed evaluator would require
a separate benchmark with warmed code and inputs.

# Primary references

[BER MetaOCaml N153 documentation](https://okmij.org/ftp/ML/MetaOCaml.html)
describes brackets, escapes, code closing and execution.
The [ocaml-variants 5.3.0+BER package](https://opam.ocaml.org/packages/ocaml-variants/ocaml-variants.5.3.0%2BBER/)
identifies the compiler implementation used in this experiment.
The [Lean 4.19 recursion reference](https://lean-lang.org/doc/reference/4.19.0/Definitions/Recursive-Definitions/)
describes structural recursion in the proof model.
