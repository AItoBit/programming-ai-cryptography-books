import VersoManual
open Verso.Genre Manual

#doc (Manual) "Information Flow for Everyday Programs" =>
%%%
authors := ["AItoBit"]
%%%

# Observe what the public caller can see

Imagine reporting a job status to a caller who may know a public counter but may not read an internal score. Returning the score would violate that contract. Returning seven when the score is zero and nine otherwise also reveals something about it, even if the score never appears in the output expression. A policy that checks only the source of assigned data misses this second dependence.

We build a terminating language and a checker that tracks both value labels and control context. The model has two cells, natural values, literals, addition, assignment, sequencing and a conditional whose yes arm is chosen at zero. There are no loops or recursive commands. The public observation is the final public cell value. The goal is to prove that varying the private cell cannot change that observation for commands the checker accepts.

The reader should know functional recursion and elementary structural induction. Lists and array indexing are unnecessary. Start by tracing the two leaking assignments, then read the expression lemma and the private-branch argument. The final section separates the universal proof from OCaml tests and states what evidence would refute an extension.

# Put labels on data and control

Call the public cell low and the private cell high. A literal or a read of low is public. A read of high is private. Addition is private when either operand is private. This deliberately ignores algebraic identities that might cancel a dependence. An expression with a private label can in principle vary when the private input changes. One with a public label must stay equal across two stores that agree on low.

A second label describes control. The checker starts in a public control context. When inspecting a branch, it combines the current context with the label of the guard. If either is private, both branch bodies are inspected in private context. The two arms are checked even if particular fixture inputs would make one arm unreachable. Assignment to high is permitted in either context because high is outside the observation. Assignment to low requires both a public expression and public control. Sequencing checks each component in the incoming context. Control from a conditional does not propagate to its following sequence because these commands terminate and every path reaches the join.

Use two stores whose low cells both equal three. Set high to zero in the first store and one in the second. A direct assignment of high into low would distinguish them. The checker refuses it because the expression is private. In the implicit example, both literal values seven and nine are public. The guard reads high and therefore makes each arm private. The checker again refuses the command. Evaluating it unchecked demonstrates the difference seven versus nine. By contrast, a high-dependent branch that changes only high or skips has equal low results and is accepted.

This small policy is conservative. Replacing the two different literals in the private branch by the same literal yields equal public outputs under this observation, but the checker still rejects the public writes. The rules protect confidentiality by maintaining simple local conditions. A relational analysis could recognize the equality of both arms, at the cost of new rules about how states are related at their exits.

# Define what a successful run means

The [Lean model](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21D-information-flow-for-everyday-programs/lean/Flow.lean) gives the exact function Run from a starting store and a finite command tree to a final store. It evaluates the guard in the starting store of a conditional and then executes only the selected arm. Sequencing passes the first final store to the second command. Assignment updates one field while preserving the other. Since every recursive call uses a strict subtree, execution terminates for every finite command. The model contains neither an interpreter-error channel nor an operation that can block.

The checker and interpreter visit at most one copy of each reachable syntax node during a single traversal. The checker can visit both arms, while the interpreter executes one. A structural cost counts visits, while arithmetic on Lean naturals also depends on operand bit length. Recursion uses space proportional to tree depth, excluding stored result values. OCaml uses machine integers. The fixed OCaml corpus keeps every resulting value small. The proof is about exact naturals, and these tests support correspondence only for the bounded corpus.

Two stores agree publicly when their low cells are equal. Noninterference says that this agreement survives every checked command. It makes no assertion that high values match. It also does not promise equal timing, allocation, intermediate public traces or instruction counts. For instance, a private guard can choose a short private update or a longer private sequence without violating final-store noninterference. A caller who can measure time observes more than this model allows.

# Prove three facts in the right order

The theorem `expression` says that a public expression evaluates equally in publicly agreeing stores. Induct on the expression. Literals yield the same value directly, and a read of low uses the premise. Reading high contradicts the public-label hypothesis. Addition has a public label only if both operands do, so the two induction hypotheses establish equal addends. This supports both assignments and public branch conditions.

The theorem `frame` says that any command accepted in private context preserves each run's initial low value. Skip and high assignment preserve it immediately. Low assignment is impossible under a successful check in this context. For a sequence, use preservation on the first step and again from its result. For a branch, the private context remains private in both arms. Use its preservation result for whichever arm the guard chooses. This argument does not have to establish that two runs choose the same arm.

The theorem `noninterference` combines both results. Consider each command constructor. The public assignment uses expression agreement, and sequencing gives the second induction hypothesis two publicly equal intermediate stores. At a public branch, the expression theorem forces equal guard values and so both executions choose the same arm. Now the induction hypothesis for that arm applies in public context. At a private branch, the guard can differ. Apply the frame theorem to each selected arm separately and connect the resulting low values using their original equality. This is the crucial change of reasoning. Simply requiring equal branches would discard the permitted high-only example.

The named checks `direct_rejected` and `implicit_rejected` establish the two negative examples. The theorem `implicit_changes_projection` verifies the unchecked result differs for the specific input pair. The theorem `harmless_private` demonstrates a private guard in an admitted program. The project audits the transitive axioms of these declarations with the Lean checker. A claim about a run accepted by an independently implemented checker also needs evidence that its rules match the checked model.

# Test implementation and proof correspondence

The [OCaml program](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21D-information-flow-for-everyday-programs/code/flow.ml) defines the same constructor vocabulary with algebraic data types. Its checking function walks the same labels and its observation function evaluates only accepted commands. For the unchecked counterexample the test deliberately calls the internal evaluator directly. That experiment checks that the policy rejects the constructed difference, rather than returning success because the examples were accidentally indistinguishable.

Run `bash code/check.sh` to compile and execute the OCaml comparison, and `cd lean` then `lake build` to verify the formal library. The OCaml generator uses six expressions and constructs atomic assignments, all ordered pairs of atoms in sequences, and all pairs of atomic branch arms under each guard. It examines every accepted command on pairs drawn from four low values and four choices per high input, with matching low values. The same harness checks the private-frame property when the command is also admitted in private context. The [worked input manifest](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21D-information-flow-for-everyday-programs/data/exercises.csv) specifies the expected small results. CI records the exact OCaml version and enumerated counts.

A generated corpus is not a statistical sample from production software and does not reproduce recursion depth, integer overflow or a network observer. It provides deterministic evidence about the executable code. The Lean proof covers arbitrary finite trees in its model. It does not verify OCaml compilation or physical behavior. Keeping these claims separate makes a disagreement useful: locate the smallest syntax tree and state pair that the program accepts or executes differently.

# Exercises and worked solutions

**Classify a direct copy.** Starting in public context, ask whether low may be assigned high. It may not, since the right-hand side has a private label. Compare this with a high assignment from low, which introduces no public effect. Evaluate the direct example using the OCaml observation function. The Lean statement `direct_rejected` checks its expected answer.

**Follow a private guard.** With low equal to three, run the unchecked conditional from high zero and high one. Its two low outcomes are seven and nine. Changing the guard makes both assignment sites subject to private control, regardless of the literal labels. The OCaml program checks both outputs, and Lean proves both rejection and changed projection. This explains why checking only expression labels is insufficient.

**Admit an independent public projection.** Replace the public assignment sites with a high assignment in one arm and skip in the other. For every low value the final low equals its start, even if the runs select different arms. This is the frame argument and the OCaml harness includes the input pair low three and high zero or one. The corresponding concrete Lean condition is `harmless_private`. For the universal result use `noninterference` with the accepted command and equal initial low cells.

# Research question and references

Can a small relational checker admit private branches with equal public effects without sacrificing the theorem? One proposal compares their public projections as symbolic functions. A competing rule checks only whether the arm syntax is identical. Generate paired arms containing commutative additions and equivalent but differently associated expressions. Record how many extra programs are admitted, then check candidate counterexamples on bounded values and prove the new rule generally. A single accepted pair of runs with different final low values refutes the soundness claim. A timing measurement concerns a different observation and must not be counted as such a counterexample.

Dennis Volpano, Geoffrey Smith and Cynthia Irvine, [A Sound Type System for Secure Flow Analysis](https://faculty.nps.edu/irvine/Publications/Publications1996/SoundTypeSys_JCS96.pdf), Journal of Computer Security 4, 1996. The paper motivates the security-type approach. This project reconstructs the explicit and implicit flow rules for a smaller total language. The [OCaml reference](https://ocaml.org/manual/4.14/) documents the executable language and the [Lean 4.19 reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proof system. Sources consulted 2 January 2027.
