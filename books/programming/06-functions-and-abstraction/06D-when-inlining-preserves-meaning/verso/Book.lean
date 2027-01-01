import VersoManual
open Verso.Genre Manual

#doc (Manual) "When Inlining Preserves Meaning" =>
%%%
authors := ["AItoBit"]
%%%

# The bug that looks like a local edit

Consider an editor that offers to inline a local definition. In
`let x = y in let y = 7 in x`, inserting the text `y` where `x`
appears changes the answer whenever the outer `y` is different from 7.
The inserted name is captured by the inner binding. With outer `y = 9`,
a correct edit still evaluates to 9. The problem is not specific to editors.
An optimizing compiler may make thousands of such transformations before it
emits any machine code.

This book assumes recursion on trees, elementary integer arithmetic, and
the ability to read a pattern match. Lean and Haskell source are included,
with the definitions paired below. You will build one substitution pass,
prove its exact semantic property, and construct an effectful program
for which the analogous rewrite is invalid.

# A language that makes scope visible

The language has integer literals, variable occurrences, addition, and a
binding with a right-hand side and a body. A variable stores the number
of binders between its use and its definition. Index zero means the nearest
binding. In the capture example, the body of the inner binding refers to
`x` at index one. The right-hand side of an ordinary let is evaluated
outside that let's scope. Its body is evaluated inside it.

The relevant Lean declarations are [`Inlining.Expr`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L3), [`Inlining.extend`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L10),
and [`Inlining.eval`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L14) in the proof library. The Haskell constructor names
are `Lit`, `Var`, `Add`, and `Bind`. In both definitions an environment
maps an index to an integer. Extending it with value `v` changes index zero
to `v` and maps index `n+1` to the old index `n`.

The mathematical environment is total. To model the usual finite environment,
start with the required bindings and extend its values arbitrarily beyond
the available range. A well-scoped expression cannot observe that arbitrary
tail. The Haskell harness checks scope independently before and after
rewriting. Its indices are machine `Int` values constrained by the test
domain. Lean's indices are natural numbers.

The pure evaluator reuses an integer every time a bound variable is read.
No state changes, errors or observations occur while computing that integer.
The result of a program is a mathematical integer. Haskell's host language
is lazy, but that implementation detail causes no difference for this
total pure value model. The separate effect interpreter explicitly threads
the state through the right-hand side and both addition operands.

# Moving terms under a binder

Renaming changes a variable index according to a function `r`.
In an addition it renames the two children. In the right-hand side of a let
it uses the original `r`. In the body it must protect index zero. Indices
above zero refer to the outer environment, so the body renaming maps
`n+1` to `r n + 1`. The result carries the extra unit of depth.

Substitution maps free indices to expressions. When it descends into a
let body, index zero stays a variable. For an occurrence at `n+1`, look up
expression `s n` and increase each free index by one. This last operation
is a renaming, including its own rules for nested binders.

```
liftRen r 0       = 0
liftRen r (n+1)   = r(n) + 1
liftSub s 0       = var 0
liftSub s (n+1)   = rename succ (s(n))
```

A common indexing error is to increment the indices of all occurrences
inside an inserted expression. This also moves occurrences bound by that
expression's internal lets. By contrast, `rename` lifts its mapping
when crossing such a let. The distinction matters even when the program
is closed because an inserted expression can contain its own bindings.

# Why the rewrite preserves evaluation

For every expression `e`, environment `E`, and renaming `r`,
[`Inlining.evalRename`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L35) identifies two computations. The first renames
`e` and evaluates it under `E`. The second evaluates the original
expression under the environment that reads `E(r(n))` at index `n`.

The variable case is the definition of that composed environment. For
addition, apply the induction hypotheses to each operand. For a binder, use
the right-hand-side induction hypothesis to show that the two newly bound
values agree. In the body, both environments give that value at zero.
At index `n+1`, both environments yield `E(r(n))`. This last comparison
is [`Inlining.renamedEnvironment`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L30), using function extensionality to turn
pointwise equality into equality of environments.

The proof of [`Inlining.evalSubst`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L66) has the same structure, with one extra
fact. After entering a binder whose value is `v`, an imported expression
`s(n)` is shifted past that binder. By the renaming theorem, evaluating the
shifted expression under the extended environment reads the original
environment on every free variable. Thus the new environment of replacement
values returns `v` at index zero and `eval E (s(n))` at index `n+1`.
That is [`Inlining.substitutedEnvironment`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L55). It closes the binder case.

Finally, [`Inlining.removeBinder`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L76) substitutes the right-hand side at index
zero and sends `n+1` to variable `n`. The environment of replacement values
is exactly the one built by the pure let evaluator. The theorem
[`Inlining.inlineCorrect`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L81) follows for all `E`, right-hand sides and bodies.
No condition about how many times a variable occurs is necessary for this
value claim. Adding effects changes the observation and the hypothesis.

# What a compiler would still need to prove

The pass is structural. Under unit-cost index operations, if a binder body
contains `m` nodes and `k` occurrences of the removed binder, and its
right-hand side contains `s` nodes, a direct tree representation builds
an output of size on the order of `m + k*s`. This is an upper bound and is
tight for some families. Shadowed index-zero occurrences do not count
towards `k`. If an occurrence lies under `d` nested binders, a direct
implementation may traverse a replacement up to `d` times while shifting.
A coarse time bound is therefore `O(m + k*(d+1)*s)` if `d` bounds depth,
ignoring integer bit complexity and the cost of looking up an index in the
composed environments. For this simple function-based implementation,
accounting for those lookups yields a conservative bound
`O((d+1)*(m + k*(d+1)*s))`. A one-pass depth-aware substitution can apply
one accumulated shift at each occurrence. That variant is an open lab task
for separate verification.

In a strict interpreter, evaluating an unused pure binding may do costly
work even when its value is unused. Inlining can remove that work or repeat
work at a multiply used binding. Both outcomes still satisfy value equality.
If an optimizer must preserve time, allocation, exceptions, divergence,
observable effects, or evaluation order, this theorem does not provide it.
The target expression language would need an operational semantics that
records those observations.

# Laboratory and solutions

The commands below assume the volume root and GHC 9.6.6. The check compiles
the Haskell interpreter with warnings treated as errors and runs samples
of finite, well-scoped programs under four outer environments.

```
bash code/check.sh
cd lean
lake build
```

## Exercise 1 · Removing the right binder

Inline `let x = 4 in x + y`. In the input body, `x` has index zero and
`y` has index one. Give the resulting syntax and explain the index change.
For the general case, prove that the evaluation equals the evaluation of
the right-hand side plus the outer binding at index zero.

**Solution.** Substitute `lit 4` for zero. Replace index one with zero
because the let being removed no longer lies between that use and its outer
binding. The result is `add (lit 4) (var 0)`. Haskell checks the transformed
syntax exactly. [`Inlining.exerciseRemovingBinder`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L91) is the general value
identity. Both sides reduce to the same expression by the definitions.

## Exercise 2 · Capture under a second binder

With outer value 9, specialize the inlining rule to
`let x = y in let y = 7 in x`. Write down the output a naïve replacement
would produce, evaluate both outputs, and identify the step responsible
for the difference.

**Solution.** The imported right-hand side is `var 0`; crossing the
inner binder raises its free occurrence to `var 1`. The result is
`bind (lit 7) (var 1)`, which reads the unchanged outer value 9.
The naïve expression `bind (lit 7) (var 0)` reads 7.
[`Inlining.exerciseShadowing`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L95) evaluates both by kernel reduction.
Haskell uses fixed, independently specified expected values for the
two assertions.

## Exercise 3 · A counterexample with observable state

Add an operation `tick` that returns the current counter and increments it.
Start at zero. Compare the original and inlined forms of
`let x = tick in x + x` and `let x = tick in 5`. Use left-to-right strict
evaluation and report the value and final counter.

**Solution.** In the first original program, the let executes `tick` once.
It stores 0, so the output is value 0 and counter 1. In the rewrite
`tick + tick`, the two calls return 0 and 1, so the output is value 1 and
counter 2. In the second original program, the let still runs `tick`,
giving value 5 and counter 1. Replacing the entire expression with 5 gives
value 5 and counter 0. The four fixtures are in `data/cases.csv`.
Their executable implementations are `execute` in Haskell and
[`Inlining.execute`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L107) in Lean. The kernel checks all four conclusions in
[`Inlining.exerciseTick`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06D-when-inlining-preserves-meaning/lean/Inlining.lean#L119).

# Evidence and research question

The Haskell run exercised 100,800 combinations of a right-hand side,
a body, and an environment. Its generator is exhaustive for the finite
family constructed by `terms`. That family includes nested lets, negative
literals and repeated references. It is not exhaustive over all syntax
trees or arbitrary-size integers. The evaluator comparison shares the
same interpreter across the original and transformed trees. Explicit
fixture values provide separate checks against common mistakes in that
interpreter. The pure Lean proofs cover all expression sizes mathematically.
There is no machine-checked refinement from the Haskell compiler or runtime
to the Lean model.

One falsifiable follow-up is whether a depth-aware substitution eliminates
the measured growth caused by repeating shifts in nested inlining. Generate
pairs of families with fixed syntax size and increasingly deep binders,
instrument every visit to a replacement node, and measure output size and
visits for both algorithms. A mismatch in either output tree falsifies the
semantic comparison, and a count increasing with depth for the depth-aware
algorithm falsifies the proposed traversal bound for those families.
Report counts separately from timings to avoid confusing allocator
behavior with tree visits.

# References


N. G. de Bruijn, “Lambda Calculus Notation with Nameless Dummies,”
  Indagationes Mathematicae 34 (1972), 381–392,
  [DOI](https://doi.org/10.1016/1385-7258(72)90034-0).

B. C. Pierce and contributors, [Software Foundations, Simply Typed Lambda Calculus](https://softwarefoundations.cis.upenn.edu/plf-current/Stlc.html).
  The named substitution example motivates the move to nameless indices.

[Haskell 2010 Language Report, Expressions](https://www.haskell.org/onlinereport/haskell2010/haskellch3.html),
  especially section 3.12. The laboratory interpreter defines its own smaller
  language and its own strict state semantics.

[Lean Language Reference, Functions](https://lean-lang.org/doc/reference/latest/The-Type-System/Functions/).
  The compiled edition pins Lean 4.19.0. The accompanying audit reports
  standard Lean axioms used by function extensionality and rewriting.
