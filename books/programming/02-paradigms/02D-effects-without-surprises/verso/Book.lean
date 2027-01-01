import VersoManual

open Verso.Genre Manual

#doc (Manual) "Effects Without Surprises" =>
%%%
authors := ["AItoBit"]
%%%

02D · Give one program language two state-and-cancellation handlers. Prove exactly when they agree, then find the shortest trace that distinguishes them.

# What survives an interruption?

Imagine a command session that increments a counter and then cancels. Does the cancellation restore the starting counter? In a system that writes progress as it goes, the increment may remain visible. In a system that evaluates inside a transaction, the counter may never expose the partial result. Choosing the handler order is a choice about which observations survive an interruption.

This project writes both interpretations in OCaml and Haskell. Lean characterizes their equality for every initial state and every finite trace in the model. The executable test compares both interpretations and both languages against an independently expressed prefix calculation.

You should know algebraic data types, ordinary arithmetic and simple recursion. You need neither OCaml 5 native effect syntax nor a Haskell transformer dependency. The project encodes effects as operations in an explicit program syntax, an approach that makes handler boundaries visible and lets both languages run the same fixtures.

# Chapter 1 · Declare operations and observations

Programs consist of a sequence of counter updates and a terminal cancellation effect. The syntax can contain later operations, but after cancellation those operations do not run. An empty program succeeds with the current counter. An update changes the counter by an integer delta and continues. Runtime fixtures use plus and minus for unit increments and exclamation mark for cancellation. The Lean program accepts arbitrary integer deltas.

We observe the normal or cancelled status together with a visible counter. The preserve interpretation has a pair of status and state. Cancellation returns the state accumulated so far alongside the cancelled status. The discard interpretation returns either a successful final value or cancellation without a state. Its observer supplies the original state when the computation cancels. This models rollback of the designated state variable. It does not claim to roll back arbitrary external writes.

A useful way to remember the types is to ask what survives a failure. In the preserve handler, the state sits alongside the outcome and survives either outcome. In the discard handler, the state sits inside the success case and disappears on cancellation. The observer then makes the starting value visible. This distinction is separate from how cancellation is requested by a thread or runtime.

## Lab 1 · Evaluate the same syntax twice

Start at seven and run plus, cancel, plus. Write both status/state observations. Then run cancel followed by the same two increments. Which programs inspect the suffix after the cancellation?

Solution. The first program preserves eight and rolls back to seven, with cancelled status in both cases. The second cancels at the starting value, so both observations are cancelled with seven. Neither cancellation path interprets the suffix. OCaml's preserve and lose functions and Haskell's keep and discard functions implement the two interpretations directly. The hand fixture contains the corresponding first-cancellation shapes. Lean's [`cancelSuffix`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02D-effects-without-surprises/lean/Handlers.lean#L66) proves independence from arbitrary suffixes when the first operation cancels.

# Chapter 2 · Derive the exact agreement condition

Summarize a nonempty program by whether it reaches a first cancellation and by the sum of deltas it executes. The summary of an empty program is success and zero. A cancellation contributes zero, reports a cancellation, and ignores its suffix. An update adds its delta to the suffix summary, preserving the suffix's cancellation flag.

The preserve interpreter accepts an arbitrary starting integer s. Inducting over the sequence shows that its output is the summary's status and s plus the summary delta. For an update, apply the induction hypothesis to the new start s plus the update. The equality of the two expressions follows by associativity. Cancellation and empty input require no recursive step. This is [`prefixPreserve`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02D-effects-without-surprises/lean/Handlers.lean#L30).

For the discard interpreter the same proof has an extra distinction. If the suffix cancels, the value returned is absent no matter which integer reached that point. If the suffix succeeds, its returned integer is the current counter plus the suffix delta. [`prefixDiscard`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02D-effects-without-surprises/lean/Handlers.lean#L42) identifies the resulting optional state. The rollback observer replaces absence by the starting counter and reports cancellation.

For a successful trace, the handlers agree. For a cancelled trace they agree exactly when s plus the prefix delta is s. Over the integers, subtraction of s gives delta zero. [`agreeIff`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02D-effects-without-surprises/lean/Handlers.lean#L54) joins these cases. In particular, requiring all executed updates to be zero would be unnecessarily strong. Positive and negative changes may cancel in the sum. On a modular counter the analogous condition would be zero modulo the machine modulus. That is a different model and needs its own argument.

## Lab 2 · Find agreement after nonzero work

Give a cancelled program where a nonzero update occurs, then both observations still agree. Explain why looking just for an increment before cancellation predicts the wrong answer for your example.

Solution. Run plus, minus, cancel. The prefix sum is zero, so both show the initial state when cancelled. An increment occurred but was offset by the decrement. The hand trace executes it in both languages and [`balancedPrefix`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02D-effects-without-surprises/lean/Handlers.lean#L91) instantiates the general theorem. To distinguish the same program using another observation, expose an intermediate state or a durable external side effect. The theorem's equality is for a final pair of status and visible counter.

# Chapter 3 · Prove that the smallest witness is small

An empty program succeeds without changing state. Every one-operation program either updates once and terminates normally, or cancels before any update. Both handlers agree in both cases. This gives the lower bound: no program with length below two distinguishes them. The proof [`shorterAgrees`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02D-effects-without-surprises/lean/Handlers.lean#L75) works for arbitrary initial states and arbitrary update deltas.

At length two, take plus followed by cancel. Preservation exposes s plus one and rollback exposes s. These values are distinct for every integer s. The theorem [`shortestWitness`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02D-effects-without-surprises/lean/Handlers.lean#L84) gives the upper bound and combines with the lower bound to prove minimal length two. Prefix minus followed by cancel is another minimum in the concrete unit alphabet. A user can reproduce the witnesses without examining an enumeration.

The interpretations traverse n operations at most once before cancellation. Their time cost is O(n), and the OCaml implementation uses a tail call for each update. The Haskell implementation uses immutable syntax and integer increments. The replay drivers retain input text and the syntax list; that representation requires linear space for a trace even when the effect simulation itself can consume a prefix. The exhaustive generator enumerates three to the power n traces at exact length n. It is for validation of a small space, not a scalable proof strategy.

## Lab 3 · Check minimality without relying on an exhaustive test alone

Produce the two minimal unit-alphabet witnesses and rule out cancellation followed by a bump. Which assumption would fail if the state were a one-element type with every update acting as identity?

Solution. Plus-cancel and minus-cancel have nonzero prefix delta. Cancel-plus stops before the update, so its prefix delta is zero. The executable test enumerates every sequence up to length six and verifies the minimal set. Lean proves minimality independently of enumeration. A one-element state space violates the premise that adding one yields a distinct value. The type of observable state matters to the result.

# Chapter 4 · Separate implementation comparisons from proofs

The corpus contains all 1,093 traces through length six, at each of five starting values. The starting values cover zero, both signs and the two declared bounds. For each of the 5,465 rows an independent Python script partitions the trace at its first cancellation and calculates the signed prefix sum by counting markers. OCaml and Haskell agreed with this oracle on every emitted row. Handler order yielded different states on 2,490 rows. Both programs rejected unknown operations, initial states outside the shared contract, an extra input field and an oversized trace.

These exact counts are properties of the selected finite corpus. They are not an estimated failure rate for cancellation in other applications. Runs were native CPU evidence for the Haskell executable and OCaml bytecode executed by ocamlrun. No latency or concurrent-invalidation claim is made. The arithmetic operators fit the stated bounds in OCaml on the recorded platform. The executable outputs and metadata are kept with the book.

## Lab 4 · Extend the observation rather than the claim

Use the supplied hand fixture to compare the complete observations of plus-cancel and plus-minus-cancel. Which proposed effect observation would distinguish executions that our final integer cannot distinguish?

Solution. Starting at seven, the runners report eight versus seven for plus-cancel and seven for both handlers on plus-minus-cancel. The oracle checks both equal and unequal cases in its exhaustive comparison. The model contains only the declared counter. A result type that hides intermediate state cannot undo a log already recorded by another handler. Add a log operation, choose whether its observation survives failure, then state a new agreement condition for the product of status, state and log. In the current project plus-minus-cancel agrees on the final integer. If the plus and minus each appended a durable log item only on one path, it could disagree on the log. A useful replication holds the integer trace fixed, adds a single observable log event and tests after the first cancellation.

# Reproduce the edition

The README records the commands and pinned versions. The project uses explicit handlers built with ordinary data types, with no claim that the proofs certify runtime effect APIs. A falsifiable extension is to ask whether a given rollback wrapper also rolls back external state. Define the observation, execute a single update followed by cancellation, and look for the first discrepancy before trying more complex concurrency.

# Primary references

[Haskell 2010, expressions](https://www.haskell.org/onlinereport/haskell2010/haskellch3.html) documents case analysis and list syntax. [State transformer semantics, transformers 0.6.3.0](https://hackage-content.haskell.org/package/transformers-0.6.3.0/docs/Control-Monad-Trans-State-Strict.html) gives the library analogue of explicit state threading. [OCaml 4.13 reference](https://ocaml.org/manual/4.13/index.html) documents the implementation language. [OCaml 5.3 language extensions](https://ocaml.org/manual/5.3/effects.html) describes its separate native effect system. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proof language.
