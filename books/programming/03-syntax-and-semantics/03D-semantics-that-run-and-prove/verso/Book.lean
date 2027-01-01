import VersoManual

open Verso.Genre Manual

#doc (Manual) "Semantics That Run and Prove" =>
%%%
authors := ["AItoBit"]
%%%

03D · Build an executable language, specify two operational semantics, and prove that every terminating trace produces the evaluator's answer.

# One program, two questions

An evaluator can tell you that setting a counter to two and adding three leaves five. A debugger has to tell you which part of the program remains after setting the counter. We want both views to explain one language. If the debugger reaches four or runs the addition before the assignment, a relationship between the two semantics should expose the error.

The language has one natural-number counter. Its five constructors are skip, set, bump, sequencing and a branch on whether the current counter is zero. Programs are trees assembled in Lean, with no parser or source strings in this project. The instructions contain no loops and can neither subtract below zero nor access a store. Basic familiarity with algebraic data types, pattern matching and implication is enough. The reasoning here uses induction on syntax and on evidence of a transition. A list of examples cannot replace either induction.

# Chapter 1 · Evaluate a command completely

For [`run`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L12), skip returns its input. Set ignores the input and returns its argument. Bump adds its argument. Sequence runs the left command and passes its result as the state for the right command. A guard chooses only one branch, based on the state at that point in the computation.

The inductive relation [`Big`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L19) says which initial states and results are related by complete evaluation. Its sequencing rule has two premises: the first command relates the input to an intermediate state, and the second relates that intermediate state to the final result. The relational guard rules each require evidence about zero or nonzero before the branch can be evaluated. The evaluator is a function. The rules describe a judgment with a proof as evidence. Keeping both makes it possible to ask whether either definition allows more than the other.

[`bigSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L27) starts from an arbitrary derivation of the judgment. In the sequence case, the two induction hypotheses identify both intermediate and final outputs. Substitute the first equality into the call to the right evaluator and use the second equality. For a guard, the guard premise identifies the matching branch. [`bigComplete`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L34) proves the reverse direction by induction on syntax with the state generalized. Generalizing matters because the right command must run at the result of the left command, which can differ from the initial state.

## Lab 1 · Decide a branch at the right time

Run the guarded command, which sets the state to six for zero and bumps by two in the nonzero branch. Predict the result for inputs zero and five. What case would reveal a machine that tests the original input after a preceding command changes it?

Solution. The results are six and seven. Run a set-to-zero followed by the guarded command from five. The earlier command changes the condition, so the answer becomes six. The executable examples assert the nested case. The two standalone outputs are proved by reduction in [`guardExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L240). The sequence clause of the evaluator gives the nested case and the corresponding relational rule uses intermediate state zero.

# Chapter 2 · Take exactly one step

A configuration is a command paired with the current state. The [`Step`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L47) rules reduce an assignment or increment to skip and update the state. A conditional chooses a branch and preserves the state during this choice. A sequence steps within its left child until that child is skip. It then hands control to the right command in a distinct transition. There is no rule for stepping skip alone.

For set-two then bump-three, initially at 99, the first step is a context step containing a set. It leaves a sequence with skip on the left and state two. The second step performs handoff. The third performs the bump. A rule that eliminates the entire left child at once can agree on the final state and disagree on where a breakpoint belongs. The precise granularity is an explicit design choice.

The executable [`next`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L112) follows the rules using an option. None marks a terminal configuration. For a sequence with a nonterminal left child it recursively tries one step on that child and rebuilds the surrounding context. [`nextSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L121) proves that an emitted successor is a transition. [`nextComplete`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L154) proves that every transition is emitted. Since a function returns one value, [`stepDeterministic`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L164) derives uniqueness of the immediate successor. These proofs concern all finite syntax trees in the defined language, without a corpus or cutoff.

## Lab 2 · Put the fourth configuration on paper

Predict the configurations reported by the sequence example. There are three transitions, so include the configuration before taking the first step.

Solution. The command starts at 99, then the left child has become skip at state two. Next the pending command is bump-three, with state still two. Finally the command is skip at five. The exact list is the right hand side of [`sequenceExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L241) and is printed by the executable. Printing only the states would hide that the middle two configurations have different work left to do. Run the terminal test to check the negative case of stepping skip.

# Chapter 3 · Prove that the endpoints agree

Define the meaning of a configuration as evaluation of the remaining command on the current state. [`stepPreserves`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L57) shows that any one transition preserves that meaning. The contextual sequence case is the interesting one. First evaluate the remaining left child before and after the transition. The induction hypothesis equates the two results. Applying the same right evaluator to equal arguments preserves equality. The handoff case is the identity behavior of skip. The branch cases use the recorded zero test.

A finite path applies either no transitions or one transition followed by a shorter path. The constructor for a zero-step path lets skip already be terminal. [`starPreserves`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L83) composes the invariant along arbitrary finite paths. This proves that all completed paths return the evaluator's result. Existence requires more. [`normalizes`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L88) constructs a terminal path by induction on syntax. For a sequence it normalizes the left child inside the sequence context using [`liftSequence`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L75), takes the handoff step, and appends the normalization of the right child. For a test it first selects a branch, then uses that branch's induction hypothesis.

[`agreement`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L101) states a biconditional for every command and initial and proposed terminal state. Big-step evaluation relates the inputs to that proposed state exactly when a finite small-step path reaches skip with that state. The forward direction uses soundness and constructed normalization. The reverse direction uses preserved meaning and big-step completeness. No determinism assumption is needed in this proof because preservation already constrains the final result.

# Chapter 4 · Give execution enough fuel

To keep the trace runner simple, use fuel for the number of steps it may take. Zero fuel returns the current counter only if the command is already skip. A successful execution is a finite path according to [`finishSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L176). Returning none means the budget was insufficient for the active command in this language. It is distinct from a stuck command, because [`nextProgress`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L201) supplies a successor to every command other than skip.

The structural weight counts one for each set, bump or control node and zero for skip. A conditional's weight includes both branches, even though only one executes. [`stepDecreases`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L196) shows that every step consumes at least one unit of weight. Given fuel at least the starting weight, the new weight fits after any single step in the remaining budget. Inducting on fuel yields [`finishComplete`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L215). A tree walk gives a linear upper bound on the number of transitions in the syntax size. The simple interpreter can revisit a long left spine on each transition, so the implementation can do quadratic tree work on nested sequence shapes before counting allocation and big-integer arithmetic. A constant-size tagged instruction representation with an explicit continuation stack would change the cost profile and would need its own invariant.

## Lab 3 · Observe budget exhaustion

Execute the sequence with two steps of fuel, then with three. Which results should the interpreter expose? Does a cutoff establish nontermination?

Solution. The smaller budget ends before executing bump-three, so the runner returns none. The larger budget returns some five. [`fuelExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L243) proves both concrete results. Try the same budget on skip with a nonzero initial state. The implementation accepts skip even at zero fuel. The general bound proves termination here. An arbitrary bounded trace in a language with loops would not prove divergence just by running out of fuel.

## Lab 4 · Compare two bracketings of a list of increments

Take three increments followed by skip. Which observation can separate equivalent left- and right-associated sequence trees? Build a right-associated chain and use the weight bound to justify the budget for ten increments.

Solution. Under natural-number addition the final counter is the same. Before that, a debugger can inspect different residual command trees. The recursive right-associated construction adds a sequence and one bump for each increment, so ten increments have weight 20. The executable uses this budget from initial state four and verifies a final state of 14. [`chainResult`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L251) proves the final counter by induction. The inductive step reduces the remaining chain at counter s+1, exactly the state generalization used earlier. [`chainBudget`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L256) proves the formula for weight, and [`chainSolution`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03D-semantics-that-run-and-prove/lean/Semantics.lean#L261) combines both claims with the completeness theorem.

# Reproduction and research

Build the proof library with Lean 4.19.0, run the examples and compare the output with the captured report. The 10,550-case grid deliberately includes both conditional outcomes, unbalanced composition and a terminal starting configuration. It supplements induction with a check that the executable harness invokes the two evaluators and reports failures. The general mathematical theorems are about the definitions in Semantics.lean. The recorded run does not validate an external code generator or benchmark the Lean runtime.

A falsifiable experiment is to compare the time and allocation spent evaluating long left- and right-associated sequences with equal numbers of bumps. First compare their clock-free transition counts. Then predeclare the number of bumps, repeating initial states, runtime build, warmup and measurement order. Record raw observations separately from the proven upper bound, because runtime allocation and integer representation affect elapsed time. A test of a proposed continuation-machine refactoring should also compare its transition correspondence after defining which intermediate states are observable.

# Primary references

[Software Foundations, Programming Language Foundations, Small-step Operational Semantics](https://softwarefoundations.cis.upenn.edu/plf-current/Smallstep.html) describes step relations, reflexive-transitive closures and equivalence proof patterns. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents inductive families, pattern matching and proof tactics.

