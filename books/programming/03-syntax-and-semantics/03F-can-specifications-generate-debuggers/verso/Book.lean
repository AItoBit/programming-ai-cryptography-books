import VersoManual

open Verso.Genre Manual

#doc (Manual) "Can Specifications Generate Debuggers?" =>
%%%
authors := ["AItoBit"]
%%%

03F · Generate a single-step debugger from named Redex rules, retain byte locations when constructs expand, and verify the trace with a separately written TypeScript checker.

# Follow the action back to its source

A debugger has to explain why a counter changed. When a language runs a repeat instruction, the debugger must also explain why the same source location can appear several times. If an interpreter lowers a repeat into a sequence, the administrative sequence has no literal keyword of its own. Attaching a fresh source number to each generated node would force the debugger to link to source ranges that were never written.

We will attach stable source IDs to the syntax before execution. Model a counter with natural-number state, assign and increment it, and compose commands left to right. Extend this core with a test of equality to zero and finite repetition. Racket drives the Redex reduction relation and records its steps. A TypeScript verifier checks complete residual syntax, the resulting counter, rule names and origin IDs. Lean uses an abstract natural-number model to prove what projects through the steps. You should know inductive trees, pattern matching and half-open byte intervals. The fixture tool supplies structured programs and their documentary source text so that parsing can be studied separately.

# Chapter 1 · Let a rule specify the stopping point

A configuration has a pending command, a counter and the origin recorded by the most recent transition. In Redex, an evaluation context is the part of a command around a hole. Start with a bare hole, or put the hole on the left of a sequence whose right side remains pending. These contexts allow matching the next command without selecting either side arbitrarily. The right command waits for a separate handoff rule that applies once the left has become skip.

For example, consider a sequence of set-one and bump-two at initial state nine. The first rule sets the counter to one and changes the left command to skip. The handoff removes the enclosing sequence and leaves bump-two as the pending command. The final bump changes the counter to three and leaves skip. A debugger that runs the whole sequence in one operation can return three and still lose both intermediate observations.

The Racket adapter asks the relation for all single transitions with their rule names, keeps the sole successor and reports it. The adapter is generic over the relation. It checks for a terminal skip and treats any other configuration with zero or multiple successors as an error. The budget detects excessive traces and bounds replay work. A Redex rule specifies a named reduction and how a state changes. The adapter supplies scheduling and output schema. Neither part chooses the meaning of a source span on its own.

## Lab 1 · Place a breakpoint before handoff

Compare the core-smoke and core-extended fixtures. Predict rule names and states in both traces. At which event is the right command still pending while the counter already holds one?

Solution. Both traces contain set, handoff and bump, with counters one, one and three. Immediately after set the command is still a sequence with skip on its left. After handoff the pending command is bump alone, even though the counter has not changed. The recorded trace and TypeScript checker test equality of both histories. The evaluator invariant [`meaningPreserved`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L97) explains why administrative reductions can have the same intermediate counter and the same eventual result. It assumes an actual modeled step, so it cannot justify merging debugger events that observers care about.

# Chapter 2 · Preserve the origin of expanded operations

Each original command has a unique numeric ID and a byte range covering its keyword in the fixture text. The fixture writer records a start offset before printing a keyword. It restricts source to ASCII, so a TypeScript string index also counts bytes here. For arbitrary UTF-8, the fixture would need a byte buffer or a mapping from encoding units to byte offsets.

For set or bump, the model emits an event with the ID of that command. For handoff, it emits the ID of the enclosing sequence. A positive repeat turns into an administrative sequence whose left child is the original body and whose right child is the repeat with its count decreased by one. All administrative nodes inherit the repeat's ID. The original body retains its own IDs even when the same body is executed more than once. A zero-count repeat emits repeat-done and becomes skip without running its body. The guarded command selects a branch without changing the counter.

[`stepOrigin`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L37) proves two statements for every successfully modeled step. Its emitted source occurs in the incoming command, and every source of the residual command also occurs there. In the sequence case which steps the child, the induction hypothesis provides both facts for that child. The outer sequence and its untouched right child keep their sites by construction. A repeat can copy and reuse sites, but its expansion only names the repeat and its body. This provides a transitive source-membership argument for a complete trace when applied one transition at a time. An origin ID alone cannot identify a dynamic occurrence. Sequence numbers remain useful for that purpose.

## Lab 2 · Step a repeat by hand

With counter seven, step a repeat of count two at ID four. Its body is bump-three at ID six. Identify which ID belongs to the expansion and which will belong to the first bump. Then run the nested-repeat fixture and predict its result.

Solution. The first step records ID four, leaves counter seven, and creates a sequence with bump-three and a count-one repeat. The bump step records ID six. The handoff later records ID four again. The nested fixture increments by two, twice in each of two outer iterations, so it ends at eight from zero. [`unrollSolution`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L145) checks the first residual syntax directly and [`nestedSolution`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L143) checks the bounded execution. The Racket generator emits the actual trace, and TypeScript checks the final eight as well as every intermediate event.

## Lab 3 · Tell the two guard choices apart

Predict the first event of a guard at ID two whose yes branch bumps by two and whose no branch sets one. Try starting states zero and nine. Is an event that changes the counter during branch selection legal?

Solution. In both cases ID two owns the choice. Starting at zero gives zero-yes and the pending bump with state zero. Starting at nine gives zero-no and the pending set with state nine. In both cases the counter is updated only by a later primitive step. [`branchSolution`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L149) checks the branches and unchanged counters. The executable zero-true and zero-false fixtures test the named rules as well.

# Chapter 3 · Verify replay against a separate implementation

The TypeScript verifier first checks that each original ID occurs once and its interval selects the corresponding keyword from the input. It then calculates one expected event from the pending command and compares the reported name, source, counter and full residual tree. Only after equality does it move to the next line. It rejects a stopped trace if it can still calculate a successor. A separate whole-command evaluator checks the final counter, including all loop iterations. Checking only a final counter would miss a wrong rule name, the wrong source, or a dropped administrative step. Checking only the shape of events would miss a step that increments by the wrong amount.

The fixture generator produces seven named traces and 80 seeded samples using a bounded set of forms and counters. The checker rejects three deliberate corruptions using a wrong origin, a wrong intermediate state and a truncated trace. Racket also tests a missing transition when the core relation receives an extension-only term, and tests execution at zero budget. The observed run checked 87 traces and 346 individual steps. The collection preserves both the original source and the named residual trace. There is no timing comparison in this experiment.

[`noStepSkip`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L90) says that when the model has no successor, evaluating that configuration leaves the counter unchanged. [`meaningPreserved`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L97) relates the big evaluator of the residual command to that of the incoming command at each transition. The recurrence for the positive repeat case is exactly the recurrence for the big evaluator. In [`replaySound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L128) induction on the budget composes the per-step invariant to show that a successful modeled replay returns the big evaluator's answer. The theorem promises partial correctness with respect to successful replay. It does not certify Redex's engine, JSON decoding, the fixture renderer or the TypeScript runtime. Those relationships are examined through executable tests.

## Lab 4 · Remove a step that seems harmless

Omit the last event from a nested replay while retaining the final result field. Does matching the declared result to whole-program evaluation suffice? Change one reported origin to an invalid ID while keeping the remaining fields.

Solution. The whole-program evaluator can still match the copied result. The independent replay rejects the shortened log because its residual command has another step. The verifier also rejects the origin mutation since it disagrees with the ID of the applicable action. The runner contains both regressions. [`stepOrigin`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L37) proves modeled source membership, while [`replaySound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03F-can-specifications-generate-debuggers/lean/Replay.lean#L128) explains why the proof about a successful complete modeled run cannot be applied to a truncated prefix.

# Chapter 4 · Understand what the construction costs

Every transition in the functional checker descends the current left sequencing spine and rebuilds that context. Let the spine depth be d. The rule-selection work is O(d) in the number of tree nodes on that path, plus copying and comparing the serialized residual trees. With B emitted events and at most N syntax nodes in a retained residual tree, a full-tree encoding can use O(BN) node records, before counting numeric encodings and labels. This bound is about the representation and cannot predict the matching cost of Redex. Nested finite repeats can multiply the number of dynamic steps. The runner caps the budget at 300 and the checked fixtures use small natural numbers so that JavaScript arithmetic is exact over the observed range.

A falsifiable extension question is whether residual trees with two different provenance policies can yield the same counter and different breakpoint locations. Declare the expected origins for inserted administrative steps and body reuse separately. Run identical source fixtures against both policies. A single differing event at a predeclared point refutes their equality under the debugger's observable contract. Expand the generator to cover deeper repeats and both guard outcomes before claiming a general result. When measuring runtime, separate compiler startup, rule application, serialization and replay checks, and retain raw paired observations.

When adding the next language feature, first write its evaluation context and decide who owns the origin of each introduced node. Then check the old traces on the extended rule set. A passing final-value test supports execution correctness on the cases tested. A passing trace test supports the much stronger observer agreement you actually specified.

# Primary references

[Racket Redex, Reduction Relations](https://docs.racket-lang.org/redex/Reduction_Relations.html) documents evaluation-context reductions, extension, and requesting the matching rule name. The reference API is used here with Racket 8.16 and redex-lib 1.21. [TypeScript Narrowing](https://www.typescriptlang.org/docs/handbook/2/narrowing.html) describes dispatch on discriminated unions, used with TypeScript 5.8.3. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents inductive types, structural recursion and proof checking.

