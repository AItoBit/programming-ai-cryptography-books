import VersoManual

open Verso.Genre Manual

#doc (Manual) "Type Inference by Example" =>
%%%
authors := ["AItoBit"]
%%%

04M · Infer types for a small functional language. Implement unification and let generalization in OCaml and Haskell, then compare principal-style outputs modulo variable names.

# Predict where a missing annotation matters

The identity function can be used once at an integer and again at a Boolean if it is bound by a let. Replacing that binding with a lambda parameter can make the same pair of calls ill typed. The body looks nearly unchanged. The difference is what the environment records and whether a use is entitled to a fresh type variable.

We build a rank-one, pure, nonrecursive let language with integer and Boolean literals, lambda abstraction, application, pairs and conditionals. Source lines are ASCII S-expressions. Each line is independent and yields one canonical type or a diagnostic class. The interpreter does not evaluate the program or support effects. You should know tree traversal, function input and output types, and finite sets. We will introduce schemes at the point where substitution by itself stops being enough.

```
(fn x x)
(call (fn x x) 3)
(let id (fn x x) (pair (call id 3) (call id true)))
```

# Chapter 1 · Turn typing rules into equations

A type is either Int, Bool, a type variable, an arrow, or a product. Assign a new variable to each lambda parameter. The type of its body determines the result type. A name takes a type from its lexical environment. A pair collects the inferred component types without requiring them to agree. The condition of an if must have type Bool. The two result branches must unify because the conditional expression has one type.

For an application, infer the type of the callee and of the argument, then create a fresh result variable. The callee must unify with the arrow from argument type to result type. For the identity example applied to an integer, start with the arrow from alpha to alpha, and another arrow from Int to beta. Comparing argument types gives alpha equals Int. Comparing result types then gives beta equals Int. The second comparison has to see the substitution made by the first.

## Lab 1 · Apply a two-part substitution

Use the first three source lines. What are the results of inference for identity alone and identity applied to three? Work out the two equations of the application.

Solution. Identity alone has type an arrow from the same unknown to itself, printed as `(t0->t0)`. Application returns Int. In the equation between alpha to alpha and Int to beta, the domain fixes alpha and the codomain propagates Int to beta. The test suite contains identity and application-shaped cases. [`propagationExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L137) executes this same arrow unification in Lean and checks the two bindings in order.

# Chapter 2 · Write a unifier that cannot create a cycle

Before combining two types, follow the current links for every type variable. Equal normalized trees need no new binding. A variable can be linked to a tree if the variable is absent from that tree. Matching arrow or product constructors yields two smaller equations which are processed under the updated links. Different concrete constructors give a mismatch. Normalizing the current links before a binding is what makes the occurs check detect indirect cycles as well as self-reference written directly.

[`replacementRemoves`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L23) proves that substituting a tree which does not contain a chosen variable removes that variable wherever it appears. The proof uses structural induction on the type. The variable case either inserts a safe tree or preserves a distinct variable. Binary constructors combine their child results. [`replacementIdempotent`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L45) follows because the second substitution has no occurrence left to replace. [`bindingSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L53) verifies that an accepted singleton binding makes its equation true. Its hypotheses include a successful bind result. The Lean file also defines a bounded solver with an independent check of the original equations. [`checkedSolution`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L125) relates a returned list of bindings to every input equation. The result is a soundness guarantee for successful checks, with no claim that a particular finite fuel limit is complete.

## Lab 2 · Distinguish a recursive type from a constructor mismatch

Compare `(fn x (call x x))` with `(call 1 true)`. Write the equation that fails in each case.

Solution. Self application requires the same type variable to equal an arrow using that variable as its argument. Without an occurs check the solver could introduce a cyclic link and then loop during normalization. An integer used as a function instead tries to match Int with an arrow. That fails immediately because the constructors differ. Both errors are in the corpus. [`selfApplicationExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L92) rejects the first binding in Lean and [`rejectOccurs`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L63) proves the rule for every distinct type containing the variable.

# Chapter 3 · Generalize only what the environment does not own

A scheme consists of a type with a set of variables available for fresh instantiation. At a let, infer the right-hand side in the old environment, including substitutions produced during that inference. Generalize those type variables that are free in the normalized right-hand type and not free in any normalized environment scheme. The fresh binding enters the environment for the body only. This is why recursive lets are outside the grammar's semantics even though a name identical to the binder can appear in the right-hand expression.

For a lambda-bound variable, the environment holds a scheme with no quantified variables, so all its uses share an unknown. For a let-bound identity with no access to an outside type variable, each call replaces its quantified variable with a different fresh variable. The pair of an integer and Boolean call therefore receives type `(Int*Bool)`. A captured variable cannot be generalized just because it occurs in a function closed over by a let. When the captured variable is tied to the outer environment, its type remains shared.

[`quantifiableIff`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L69) formalizes the set membership test. In Lean a list can retain repeated occurrences, and the claim concerns membership, whereas both host implementations store a set. [`keepsCaptured`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L73) is the immediate exclusion theorem for anything free in the environment. In the host implementations scheme instantiation replaces only the quantified variables. It visits each type constructor without changing the outer environment.

## Lab 3 · Compare let polymorphism with a lambda parameter

Compare the let-bound identity example with `(fn f (pair (call f 3) (call f true)))`. If the lambda parameter were treated as a let-bound name, which observation would expose that defect?

Solution. One use of the let scheme instantiates at Int. The other instantiates independently at Bool. The expected pair therefore succeeds. The lambda parameter has one type for both calls. Its domain is already fixed to Int by the first call and cannot also be Bool. The paired golden fixtures test acceptance and rejection. [`identityExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L85) checks the two independent instantiations in Lean.

## Lab 4 · Find the captured variable

Predict the result for `(fn a (let f (fn b (pair a b)) (pair (call f 1) (call f true))))`. Which variable appears in both components of the final type?

Solution. The inferred type is `(t0->((t0*Int)*(t0*Bool)))`. The type of a is t0 and remains shared across the inner calls. The binder b introduces a variable eligible for generalization, so the uses can differ. [`captureExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04M-type-inference-by-example/lean/Inference.lean#L89) computes the occurrences of the eligible variable and shows that the captured one is absent from that list. The golden fixture checks the full printed type, including the shared t0, rather than comparing the outer type constructor alone.

# Chapter 4 · Compare structures without comparing names

The two engines share a grammar and observable output but have independent source implementations. OCaml carries an explicit mutable inference state. Haskell carries its fresh counter and equation list in a state transformer over an error result. Each engine normalizes the final type and numbers unknowns by the order of their first occurrence while traversing the tree from left to right. Repeated occurrences retain the first number. Comparing this canonical rendering compares a pair type and its variable relationships, even when allocations differed during inference.

The executable replay compares both engines with 22 fixed cases and 300 generated expectations. Generated cases vary binder names, numbers and the placement of self-application. Golden cases cover lexical closure, ordinary alpha-renaming, a captured inference variable, conditional branches, type mismatch, unsupported syntax and the occurs check. This sample does not cover every well-typed term. The Lean results certify the constraint transformations and generalization model that are explicitly defined there. No full principal-typing theorem or verified correspondence to the two external programs is claimed.

A fresh ID is constant-time in the fixed-size implementation. Looking up a substitution entry scans an association list. Normalization can chase long chains and revisit repeated type subtrees, and generalization scans the types in the current environment. The size of an expanded inferred type itself can grow under repeated instantiation even when the source is short. No near-linear claim is warranted for this implementation. The examples cap each source line at 500 tokens and use no recursion in the source language.

# Try to refute an implementation choice

Hold the input grammar and normalization fixed. Generate nested lets which capture many shared variables, then compare the current unifier with a path-compressing implementation that must preserve the occurs check. The first different canonical type or error refutes their observed equivalence. A separate benchmark should retain type-tree sizes, the chain depth, compiler flags, seed, and every paired runtime observation. The current corpus records agreement and exact outputs. It supplies no measured runtime advantage for either representation.

# Primary references

[Damas and Milner, Principal Type-Schemes for Functional Programs, 1982](https://www.cs.tufts.edu/comp/150FP/archive/robin-milner/damas-milner-original.pdf) is the primary reference for let generalization and Algorithm W. [The OCaml 4.13 reference manual](https://ocaml.org/manual/4.13/index.html) documents the host type and module features. [GHC 9.6.6 User's Guide](https://downloads.haskell.org/ghc/9.6.6/docs/users_guide/) documents the compiler used here. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the formal model's inductive definitions and proofs.

