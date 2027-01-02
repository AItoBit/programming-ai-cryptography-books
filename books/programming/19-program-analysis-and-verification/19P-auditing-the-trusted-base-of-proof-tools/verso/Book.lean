import VersoManual
open Verso.Genre Manual

#doc (Manual) "Auditing the Trusted Base of Proof Tools" =>
%%%
authors := ["AItoBit"]
%%%

# Read a green proof build with care

The optimizer for a small language removes an addition by zero, emits stack code and discards a write that is immediately overwritten. A reviewer sees a proof build pass. What can that reviewer conclude about the transformations? The answer depends on which statements the build checked, what assumptions they use and how closely their models resemble the compiler. If the machine evaluates an expression using bounded arithmetic or if a store has an observable trace, a theorem over a smaller model can be correct and still fail to justify the proposed production change.

This book develops the same three obligations in Lean 4 and Rocq. A Python laboratory calculates independent finite consequences, times a defined set of proof commands and checks the assumption inventories. The point of using two proof systems is to make the evidence inspectable. The proof developments express related logical claims in separate languages. Agreement across them is additional evidence about the intended model, with shared choices about the model itself. A comparison with a production compiler would require its semantics and correspondence proof.

You should be comfortable with functions, structural induction and simple interpreters. Each chapter begins with a hand calculation. Work through the three local examples first if you are new to compiler reasoning. If your goal is auditing, start with the evidence table in the laboratory, then use the examples to decide which rows support which claims.

# The evidence boundary

A semantic statement has a mathematical language, an evaluation rule and an observation. Here the values are natural numbers. A pure expression produces one number. A stack program produces either a stack or an underflow failure. A store is observed by reading a slot after a sequence of writes. By choosing the observation before proving the transformation, we can tell whether a changed behavior is inside the intended contract.

There are four layers in this project. The definitions specify the model. A checked proof term establishes a claim about those definitions. A test compares selected observations with an independent calculator. Timing measures particular invocations on a particular runner. Each layer can expose a different mistake. A hand-written lemma can prove the wrong observation. A test can miss an input. A command can have a long startup cost. An assumption inventory can reveal that a theorem obtained its result from a declaration with no checked body.

Consider the equality between two pure expressions. A kernel knows what the definitions in its environment mean, and type checks a term whose type is that equality. The parser, elaborator and tactics help construct the term. Their successful execution is valuable, but the type checked term is the proof artifact. The separation explains why replaying a proof script and rechecking a compiled object are distinct workloads. It also explains why importing a result requires care about its dependencies and about which checker is used.

# Keep the observation when folding

The pure expression grammar has three forms. A literal denotes a natural number. The variable denotes the natural number supplied by an environment. An addition evaluates both subexpressions and adds them. Evaluation terminates because both recursive calls consume strict subtrees. The optimizer recognizes one pattern at the root. When the right child is literally zero, return the left child. In every other case retain the addition. There is no traversal in this pass. Its match examines a fixed number of constructor tags.

Take an environment with value five. The expression with a variable on the left and literal zero on the right evaluates to five plus zero before the pass and to five afterward. The proof does not depend on the value five. Partition the right operand by constructor. For the variable and the addition cases, the definitions reduce to identical expressions. For a literal, partition on zero and successor. The successor case again retains identical expressions. In the zero case, natural number addition has right identity, so the denotation of the optimized expression equals the original.

The claim is `Fold.preserves` in [Lean](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/19-program-analysis-and-verification/19P-auditing-the-trusted-base-of-proof-tools/lean/AuditCorpus/Fold.lean) and `preserves` in [Rocq](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/19-program-analysis-and-verification/19P-auditing-the-trusted-base-of-proof-tools/code/rocq/Fold.v). It quantifies over every left and right expression and every variable value. The completed example theorems instantiate the proof model with the zero case and check the expected number. Python also tests a flawed rewrite that discards a nonzero operand. For the variable at five plus one, the intended result is six. The wrong rule gives five.

Two omissions are worth noticing. The theorem makes no claim about allocation, branch counts or evaluation cost. It also abstracts away effects, so the observation contains no evaluation trace. For example, adding a strict language node that returns zero only after logging must preserve the log if trace is part of the semantics. A structural match on a plain literal and a semantic test that an arbitrary child can evaluate to zero are different optimizations. The latter would need a proof that removing the child preserves all selected observations.

The finite oracle tests variable values zero through three and a layer of sums over five atoms. The single worked input at five exercises a value outside the grid. With unbounded natural numbers, addition has a cost that depends on operand representation and size. In a constructor-count model, evaluation visits every node once. This is the appropriate measure for discussing structural recursion. The proof replays without assuming a unit cost for arbitrary-precision arithmetic.

# Simulate a stack compiler

The source grammar in the compiler experiment contains literals and addition. A source expression denotes one natural number. Target code has pushes and an add instruction. Push prepends a value to the stack. Add consumes a right operand and a left operand in that order and pushes their sum. If fewer than two operands are available it produces failure. The target interpreter recurses on remaining instructions, so even a malformed finite program terminates.

Read the stack top first. Compilation of two plus seven emits push two, push seven, then add. With an initial stack containing eleven, the successive stacks are two above eleven, seven above two above eleven, then ten above eleven. The output confirms that the initial stack sits below the computed result. Run add on a stack containing only zero and it fails. This negative case rules out an interpreter that silently fills missing operands with zero.

A proof restricted to the empty program suffix and empty initial stack gives too weak an induction hypothesis. The compiled left operand runs in a context that still has to compile the right operand and add. The compiled right operand starts with the left value already present. The more useful theorem quantifies over both an accumulated tail of instructions and an arbitrary initial stack. Executing the compiled prefix followed by that tail is equal to executing the tail immediately with the source expression's value placed on the stack.

The emitter takes the tail as an input. For a literal, it simply prepends a push. For addition, it inserts the add instruction at the beginning of the tail, compiles the right operand into that new tail, then compiles the left operand in front. The resulting instruction order still evaluates left first. A continuation in this setting is ordinary remaining code. The compiler constructs a list around it without evaluating the target program.

Prove simulation by induction on the expression. In the literal case both sides reduce by the push rule. In an addition case apply the left induction hypothesis with the emitted right-hand code as the continuation. Now the left value sits on the stack. Apply the right induction hypothesis with the add instruction and the original tail as continuation. The two computed values are in the order the machine expects. Reducing add constructs the source sum and resumes the original tail on the same stack as the theorem's right-hand side.

The exact statement is `Compile.simulation` in [Lean](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/19-program-analysis-and-verification/19P-auditing-the-trusted-base-of-proof-tools/lean/AuditCorpus/Compile.lean) and `simulation` in [Rocq](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/19-program-analysis-and-verification/19P-auditing-the-trusted-base-of-proof-tools/code/rocq/Compile.v). The `correct` theorem specializes the suffix and stack to empty. The `bad_stack` and worked examples exercise failure and nonempty-stack preservation directly. Tail code can also fail. The simulation relates the whole final option value, including the failure caused by a suffix that needs more operands than it receives.

Each source node contributes one instruction and a continuation emitter avoids repeated concatenation of already-built prefixes. An interpreter using linked lists takes a constant number of stack list operations per instruction. The Python reference uses list copying for clarity, which can make its runtime depend on stack depth. The measured commands in the laboratory process proof files. Those timings do not measure the performance of this source language or of the Python emulator.

An addition-only language is also a limited witness for instruction order. Reversing its two operands preserves addition. A robust extension introduces subtraction under a specified arithmetic model. For instance, on natural numbers with truncating subtraction, two minus seven is zero and seven minus two is five. An ordinal position test for operand order should use a noncommutative operation. A changed interpreter or compiler would then need a reworked simulation and a fresh negative test.

# Eliminate a shadowed write

Let memory be a total function from natural-number slots to natural-number values. A write to slot p with value a creates a new function. A query at p returns a. A query at a different slot returns the previous value. This model records final values. It treats reads as observations when they are performed explicitly. There is no concurrent observer, volatile memory or faulting store in the language.

Take memory initially zero. Write one at slot three and then two at slot three. Reading slot three at the end produces two. A single write of two yields the same final value at all slots. For the proof fix any query. If it is the updated slot, the last write controls the result on each side. Otherwise both writes fall through to the original memory on the two-write side, and the remaining write does so on the one-write side. No equality of function values has to be introduced to state this theorem. It is an equality for every query.

Change the second slot to four. Reading slot three now returns one, and removing the first write leaves it at zero. The `distinct` theorem uses the explicit premise that p differs from q. It queries p, uses inequality to pass through the second write, and uses equality to obtain the value of the first write. Find `Store.shadow` and `Store.distinct` in [Lean](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/19-program-analysis-and-verification/19P-auditing-the-trusted-base-of-proof-tools/lean/AuditCorpus/Store.lean), with corresponding declarations in [Rocq](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/19-program-analysis-and-verification/19P-auditing-the-trusted-base-of-proof-tools/code/rocq/Store.v). The final example assigns slots three and four and reads the retained one.

The equality check is one natural-number comparison in the abstract cost model. A read through a chain of persistent closures may traverse up to the number of retained writes. Shadow elimination removes a redundant test and a closure in this model. An array implementation may instead pay for two writes immediately and use a constant-time read. Performance depends on representation. Neither representation changes the theorem's observation about the final queried value.

The same-slot premise is also narrower than a statement about machine memory. Assumptions about byte widths, partial writes and address aliasing would enter a lowering proof. A write of a wide word and a later byte write at the same address can leave some bytes unaffected by the later write. An intervening read may see the earlier value, even in a sequential program. Be precise about the region, the ordering and the observer before using this identity in a real compiler.

# Build an audit record that can be reproduced

Use Linux with a working Docker installation, Python 3 and the Lean toolchain in the volume. Run `bash code/check.sh`. It records the output from the Lean and Rocq version commands, Python's version and CPU metadata. The Rocq image is selected by the verified digest of the official version series. The digest is saved in `evidence/audit/rocq-image.txt`. Set `ROCQ_IMAGE` to that digest when replaying the published run. Tool installations and image download are outside the timed interval.

The Python script `code/exercises.py` provides the independent finite observations. It enumerates 3,600 fold observations, 270 compiler observations and 256 store observations, then checks hand-written altered cases. The program supplies executable data and fails on a disagreement. Its expression syntax is close to the proof definitions so a reader can see what each sample represents. Its finite domains leave expressions of greater depth and other environments to the universal theorems.

The Lean files issue `#print axioms` for each theorem selected for the audit. The checker parses ten outputs and accepts either an empty dependency set or a set consisting of the pre-existing standard constants listed in the script. The distinction matters when a library carries a genuinely new proposition with no proof. Some Lean libraries use classical logic or quotient principles. Reporting those names is more informative than describing all passing proofs as axiom free. A synthetic hole or a shortcut reported as an additional dependency would fail this laboratory's policy.

Rocq files issue `Print Assumptions` for the corresponding ten statements. The script requires each report to be closed under the global context. The name of this message refers to the logical assumptions needed by the declaration as reported by the system. It does not remove the checker, its trusted semantics or the effect of importing an incorrect model. Rocq checks the compiled objects again with its object-checker executable in the objects' load-path namespace. The underlying standard-library files are dependencies of that invocation. Verify that the loaded objects come from the selected source and image before treating the result as evidence for a particular build.

# Compare costs without mistaking unlike workloads

The logs retain seven measured invocations of each file and phase, after one warm-up invocation. The Lean operation is source-to-object elaboration and checking. The Rocq operations are source compilation and object recheck. Each sample launches a fresh prover process. The Rocq samples run inside a single container and exclude container startup. Every sample includes process startup, file processing, proof checking and the normal artifact or log costs of that command. The timings are elapsed wall-clock nanoseconds, summarized as milliseconds. They cannot separate kernel reduction from the parsing, loading, tactic and serialization bundled by the command.

Inspect `evidence/audit/timings.csv` to recover individual observations and `summary.csv` for counts, minima, medians and maxima. The summary rejects missing phases, duplicate keys and nonpositive durations. Group all comparisons by phase and module. A source build and an object recheck are different units of work. A comparison of proof engines on these files depends on the libraries loaded, container boundary, process cost and how the claims are encoded. The file size and the number of theorem declarations are descriptive controls and are insufficient to normalize those differences.

The predeclared question is whether, on this corpus and runner, independent Rocq rechecks have smaller median elapsed time than their corresponding source compilation. A reversal for any module refutes the blanket statement for this run. A second question is whether the ordering of times survives disabling the warm-up or changing the number of repetitions. These questions concern a bounded experiment. Shared CPU scheduling, filesystem state and startup cost can dominate small proofs. Minima and maxima show observed spread. Seven repeated measurements on one runner do not provide a reliable estimate of variability across machines.

An extension can separate startup from checking by comparing the same import file with and without a group of comparable proofs. One explanation for a small total difference is that initialization dominates. Another is that cheap individual proof terms make the differences hard to isolate. Increase the number of theorem instances with a fixed strategy and measure the slope in a fresh process per size. Verify that each new instance is distinct enough to prevent reuse from making the experiment trivial. A nonincreasing slope with fixed import load would challenge a simple per-theorem cost model.

## Observed run

For Fold, the median elapsed Lean source invocation was 148.808 ms, with a range from 143.366 to 150.98 ms. The median Rocq source invocation was 73.803 ms, with a range from 71.734 to 76.095 ms. The median Rocq object recheck was 181.3 ms, with a range from 178.775 to 182.683 ms.

For Compile, the median elapsed Lean source invocation was 168.139 ms, with a range from 163.763 to 181.335 ms. The median Rocq source invocation was 130.612 ms, with a range from 124.496 to 131.105 ms. The median Rocq object recheck was 5830.851 ms, with a range from 5799.015 to 5911.579 ms.

For Store, the median elapsed Lean source invocation was 106.914 ms, with a range from 104.48 to 118.07 ms. The median Rocq source invocation was 124.991 ms, with a range from 120.379 to 126.89 ms. The median Rocq object recheck was 5602.415 ms, with a range from 5536.494 to 5638.29 ms.

The Rocq object recheck had a strictly smaller median than source compilation for 0 of these three modules. Each median groups seven invocations under the protocol above. The full series and the runner description accompany the edition.

# Exercises

Begin with the worked zero-fold example. Predict the result at variable value five and show what fails when the right literal is one. Write down the equality that a deletion rule would need. Decide which case of the proof stops applying.

Compile two plus seven with a stack containing eleven. Run each instruction by hand. Then try an add with only one stack element. Explain why the empty-stack compiler theorem cannot serve as the induction hypothesis for the right subtree.

Write one to slot three and two to slot four. Decide whether it is legal to discard the first write. Give a query that distinguishes the two programs. State the different-slot premise in terms of the two concrete slot numbers.

# Worked solutions and verification

The folded variable at five evaluates to five. For right literal one the expression evaluates to six, so discarding the right operand changes the observation. The root optimizer retains this addition because the literal is a successor. The Lean and Rocq worked examples prove the equality in the zero case and prove the nonzero counterexample. The Python solution runs the positive case and the nonzero counterexample, and the finite loop checks the same behavior for every chosen operand and environment.

For the stack, write snapshots eleven, two above eleven, seven above two above eleven, ten above eleven. A one-element stack produces failure when executing add. The proof of the right-subtree result must tolerate an existing left value on the stack and a suffix still containing add. The simulation theorem supplies exactly these parameters. Both proof projects check the concrete stack result and the underflow example, and the Python executable reproduces each result plus a program whose compiler would incorrectly emit too few operands.

Query slot three. The two-write program returns one and the one-write program returns zero in the model. The hypothesis is that three differs from four. The distinct-slot theorem produces the original write's value and both proof projects contain the worked query. The Python executable implements the same exercise with a map and checks the changed result if the write is removed. The map represents only the queried finite fragment in the examples. In the proof, memory is a total function and the generic theorem allows any initial memory.

Finally use the recorded checks to classify the evidence. The exercise answers are terms checked against their mathematical definitions and tests over finite executable observations. The clocks are measurements of command invocations. If a reader reproduces a proof failure, they should report the exact proposition, source revision, command and assumption output. If the timing differs, report the raw series and environment rather than changing a theorem to fit a timing claim.

# References

Xavier Leroy, [Formal verification of a realistic compiler](https://xavierleroy.org/publi/compcert-CACM.pdf), Communications of the ACM 52, 2009, pages 107–115. Its semantic-preservation work motivates our separation of source observation, target observation and compiler simulation. Our corpus reconstructs the method on a different and deliberately smaller language.

The project uses the [Lean 4.19 reference](https://lean-lang.org/doc/reference/4.19.0/), [Rocq 9.0 reference](https://rocq-prover.org/doc/v9.0/refman/) and the [official Rocq image announcement](https://discourse.rocq-prover.org/t/docker-image-of-the-rocq-prover-rocq-rocq-prover-9-0/2545). The public audit logs keep the exact tool versions and image digest. References checked on 2 January 2027. The scope is the trusted base of these checked statements and a reproducible check protocol for this corpus.
