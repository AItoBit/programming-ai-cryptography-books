import VersoManual
open Verso.Genre Manual
#doc (Manual) "Macros That Respect Names" =>
%%%
authors := ["AItoBit"]
%%%

# A temporary with somebody else's name

Suppose a pipeline macro saves a seed in an internal variable
called carrier. The caller already uses carrier to hold a fee.
The first stage adds the fee to the current value. A source
rewrite that reuses the caller's carrier accidentally adds the
seed to itself. The spelling looks plausible, the program still
compiles, and a simple test with a different variable name
misses the error.

In this book you will build the same pipeline in Racket and
Common Lisp, trace its lexical bindings and test the expansion
beside deliberately conflicting names. You should know functions,
lexical binding and lists. The Lean model isolates the lookup
invariant behind the repair. The executable tests establish
which expansion actually runs in the two language implementations.

# Specify the pipeline first

A seed expression is evaluated exactly once. Each stage supplies
a pair consisting of a binder and a body. Evaluate the body
with that binder referring to the result so far. A stage
binder's scope is its own body. Its occurrence in a later stage
is resolved again in the caller's context unless rebound by
that later stage. Stages run in order. A pipeline with no
stages returns the seed's value.

Think of the two roles of a name. The caller may intentionally
supply a binder named name and use it in that stage. The
implementation may save an intermediate value in a temporary.
The temporary must not change the meaning of a reference
that the caller supplied. A fresh temporary identity is what
makes the latter requirement compatible with the former.

# Racket carries lexical context

In the Racket implementation, syntax-rules matches a seed
and a leading stage. It expands to a let for the seed and
another let for the caller's binder. Then the macro expands
the remaining stages. The seed temporary is an introduced
identifier. Its binding and its references are related by
the hygienic expander even where the token has the same
printed name as the caller's identifier.

Observe the supplied expansion diagnostic. The printed names
can still look alike after syntax objects are converted to
data. The printout drops some of the lexical context, so the
test in the caller's scope, not the printed symbol spelling,
establishes what was bound. A deliberately bad syntax transformer
uses datum-to-syntax with the caller's context to introduce
the helper name. It demonstrates that bypassing hygiene here
can produce the undesired capture.

# Common Lisp supplies a fresh symbol explicitly

In the Common Lisp implementation, a macro function rewrites
the S-expression. It traverses the stages and generates a fresh
uninterned symbol per temporary with gensym. The generated
let and its reference share that symbol object. The caller's
interned symbol with a similar print name is a different
identity. The caller supplies the stage binder itself, so
that binder does intentionally scope over its stage body.
The expansion uses lexical lets under the usual lexical
binding assumptions. The test avoids dynamically declared
special variables, which would introduce different rules.

The archive includes a macroexpand diagnostic. In the Common
Lisp case the test checks the package of the new temporary
symbol directly. A negative control deliberately constructs
the let using the same interned helper as the caller. Both
systems then produce four for a seed of two and an outer
fee of 100. Their correct implementations both produce 102.

# Check evaluation and scope with real programs

For each tested input i, set the outer carrier to 100 plus i
and the outer name to 700 plus i. The seed expression increments
a counter and returns i. The first stage binds name to i and
adds the outer carrier, yielding 100 plus twice i. The second
stage doubles that value and adds the outer name. The result
therefore equals 900 plus five times i. The original values
of both caller variables must survive, and the seed counter
must be one. Observe that the first binder cannot leak into
the second body.

```
bash code/check.sh
(cd lean && lake build)
```

Run 64 caller environments in each language and compare their
rows with this independently computed arithmetic. The
fixtures also check a zero-stage pipeline, nested invocations,
and the intentionally capturing expansion. Validation
compares values and side effects rather than only whether the
macro expands. There is no throughput experiment here.
The bounds on compile time below describe the construction,
rather than measurements of either compiler.

Each stage contributes a constant number of binding nodes
plus its user body. The recursive builder visits the list
of stages and hands each nested expression forward once.
The size of the emitted term is linear in the stage count
plus the size of the supplied expressions. Details of
syntax-object allocation, reader work and compiler expansion
time are implementation-specific. The runtime cost is the
work of evaluating each body and binding its result, with
no repeated evaluation of the seed.

# Prove an abstract lookup law

A Lean environment maps numeric name identities to values.
The definition bind replaces the value for one name and
leaves the rest alone. The theorem `binderVisible` reads
the just-bound name. The theorem `unrelatedRead` assumes
an unequal lookup key and shows that its old value survives.
`stageRead` compares a stage with and without a helper.
For a key distinct from the helper, first split on whether
the key is the caller's binder. If it is, the inner binding
supplies the requested stage value. Otherwise neither
binding can change the old caller value. This proof does
not establish that either macro expander created the desired
identity. Racket's syntax and Common Lisp's gensym are
the implementation mechanisms tested by the native corpus.

# Exercises and solutions

## Capture the caller deliberately

Set the outer carrier to 100 and use seed two with a stage
that adds carrier. The safe result is 102. The bad macro
makes carrier the seed and gives four. Use the complete
native negative controls and `exerciseCollision` for the
modeled environment. The difference occurs at lookup of
the free occurrence, not in the arithmetic operation.

## Keep an outer binder available in a later stage

For seed three, outer carrier 100 and outer name 700, use
the two-stage example above. The first stage computes 103
under its own name. The second computes twice 103 plus
700, or 906. `exerciseLaterStage` checks the arithmetic.
The native corpus applies the same principle to values
that vary across inputs and checks that both caller slots
remain unchanged.

## Compose nested invocations

Use seed three, run a nested stage that adds two, then
double. The nested result is five and the final result is
ten. Inner and outer stage binders can have the same name
because their scopes are nested by construction. Both
native tests execute the expression. A zero-stage subpipeline
is an identity and stops the recursion, as
`exerciseNoStages` records in the model.

# A falsifiable follow-up

Can a refactoring that wraps a caller's body in another binder
preserve every original free reference? Generate families
of pipelines at increasing nesting depth with
fresh and deliberately colliding helper identities. Include a
mutation that reuses a caller identity at only the innermost
expansion. If a test can distinguish that variant only at
one nesting depth, examine what its expansion observer omits.
A failure outside the tested lexical subset does not refute
the lookup lemma; it can refute an overly broad claim about
the macro implementation.

# Primary references

The [Racket pattern macro guide](https://docs.racket-lang.org/guide/pattern-macros.html)
describes lexical scope and hygiene. The
[Common Lisp HyperSpec entry for gensym](https://www.lispworks.com/documentation/HyperSpec/Body/f_gensym.htm)
specifies fresh uninterned symbols. The lab targets the
macro behavior of the exact Racket and SBCL releases
recorded in its runtime evidence.
