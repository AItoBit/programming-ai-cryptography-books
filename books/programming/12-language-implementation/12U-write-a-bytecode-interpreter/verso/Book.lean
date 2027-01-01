import VersoManual
open Verso.Genre Manual

#doc (Manual) "Write a Bytecode Interpreter" =>
%%%
authors := ["AItoBit"]
%%%

# A program small enough to trace

A tree evaluator walks the structure of an expression. A bytecode interpreter walks a numbered sequence of instructions. That difference becomes visible the first time an incorrect jump skips the instruction that should have produced an answer. This book builds both evaluators for a language with one local variable, conditional expressions and unary function calls. It then detects an incorrect arithmetic instruction by comparing execution states. You need to know functions, lists, loops and basic Python or Rust. You can follow the proof with structural induction on paper before opening Lean.

The running example chooses between two branches using the value of the local `x`. When `x` is zero, return 9. Otherwise, call `twice` on `x` and add 1. Predict each trace before running the fixture. At 0 only the test and zero branch should execute. At 2 the call receives 2, produces 4, returns to its caller, and the caller adds 1. The answers are 9 and 5.

# Source contract

Source expressions are JSON arrays. Their tags distinguish a literal, a reference to `x`, addition, an if-expression and a call with one argument. The test expression is evaluated once. Zero selects the false branch. Every other value selects the true branch. Each named function receives its own `x`. Ordinary arguments are evaluated in the caller. A definition can call another definition. The fixture evaluator is used on acyclic call graphs. The bytecode machine additionally bounds execution by fuel so a malformed or cyclic input cannot run forever.

We use unsigned 64-bit words. At the boundary of the range, adding 1 to the largest word produces 0. Python models that rule with a bit mask, Rust implements it with `wrapping_add`, and Lean uses reduction modulo the number of distinct words. The resulting equality says something about arithmetic as well as control flow. An implementation that uses unbounded Python integers without the mask can pass every small fixture and still choose the wrong branch after overflow.

# From syntax to an instruction stream

A literal pushes a word. Loading a local pushes the current argument. Addition compiles its left child first and then its right child. The machine pops the right operand first because it was produced last. Fix this convention even when the motivating operation happens to commute. A future subtraction needs the original order.

A branch starts by compiling its test. The compiler emits a placeholder conditional jump, adds the true arm, emits a second placeholder jump, and adds the false arm. The first target is the start of the false arm. The second target is the first instruction after both arms. The conditional jump consumes the test word. Each arm produces one word. If the true arm fell through into the false arm, the final stack check would catch the extra word even if both arms happened to return the same result.

Function entries are absolute positions in the module. The compiler records each entry after it emits the caller, then resolves call labels in a second pass. A frame stores the return PC, the caller's local argument, and the stack height at the call boundary. To see why the height matters, evaluate 9 plus a call. The 9 is on the stack when control enters the function. A faulty callee that performs arithmetic without pushing operands must fail without consuming the 9.

# Interpreting and debugging

In the fixture for 7 plus 2, instruction zero pushes 7, instruction one pushes 2, instruction two adds, and instruction three halts. Both implementations record the state before executing an instruction. Changing ADD to SUB leaves the trace equal up to the entry of instruction two. The first difference appears before instruction three, with 9 on the correct stack and 5 on the changed stack. The previous PC names the instruction that produced the disagreement. Reporting that PC avoids blaming HALT, which merely observes its input.

The Python tree evaluator never reads bytecode. The Python stack interpreter and the Rust stack interpreter execute the same serialized code. Comparing only those two interpreters could miss a miscompiled jump that both follow. Comparing their outputs with the tree adds a separate observation. A trace agreement adds localization when there is an execution difference. A common misunderstanding of the source contract could still be present in all three, so begin with the hand traces.

Reject a return outside a frame, a jump outside the code array and any instruction that reads below the frame floor. Bound the run length independently of these checks. An in-bounds self-jump is malformed for this workload but neither jumps outside the module nor touches the stack. The test deliberately executes it until fuel is exhausted.

# Correctness and cost

The proof uses a continuation, the code that should run after an expression produces its result. For any suffix of code and any initial stack, compile the expression, run the resulting program, and compare it with running the suffix directly on the stack extended by the expression's value. This is stronger than comparing empty-stack executions. It states that a compiled subexpression can run above values already saved by its caller.

In `compiler_correct`, the literal and local cases perform one push. For addition, the induction hypothesis for the left child lets us start at the compiled right child with the left value already on the stack. Applying the right hypothesis gives the operands in the required order. For a conditional, compile the test and split on whether its value is zero. Only the induction hypothesis for the selected arm is needed. For a call, compile the argument, start the compiled body with an empty model stack and the new local, and use the body hypothesis to obtain a singleton result. The caller's original stack and local then satisfy the continuation contract. `leaves_one_word` chooses the empty continuation.

Lean expresses control flow as structured code and expands source calls into explicit bodies. The proof covers finite expression trees in that model. The executable bytecode uses numbered jumps, labels, bounded instructions and dynamically stored frames. The paired tests exercise the correspondence with those details. They do not prove arbitrary jump relocation, bound source recursion or establish a machine-checked refinement of either executable.

For a finite source module with N syntax nodes, the compiler emits O(N) instructions and resolves calls in a linear pass assuming expected constant-time name lookups. Execution without traces costs O(E) for E executed instructions under the fixed word model and amortized stack operations. The trace serializes the stack at each instruction. Its cost grows with the sum of live stack lengths and can be quadratic in the executed length. Compare dispatch rates with tracing disabled if you extend the benchmark.

# Laboratory and exercises

Run `RUSTUP_TOOLCHAIN=1.87.0 bash code/check.sh` from this volume. It compiles the Rust machine, compares twelve programs at four arguments with the independent evaluator and compares full traces across both bytecode implementations. Test programs are in `data/programs.json`. The same run exercises malformed instructions, a protected caller operand and compiler rejection of an unresolved name. See `evidence/runtime.log` for the verified toolchain and output.

## Exercises

**Conditional trace.** Explain which of the literals 5 and 9 are emitted and which can be loaded at runtime when the input is zero. Write down the expected answer and identify the instruction that consumes the test.

**Call isolation.** Place a value under a call argument. Then try a callee that attempts ADD immediately. What avoids a silent deletion from the caller's stack? Trace a successful call to twice with argument 4 and a caller local of 3.

**First divergent instruction.** Without modifying the original fixture, change 7 plus 2 to execute subtraction. Compare the full traces and decide which PC the diagnostic should report.

**Research question.** When do full traces change dispatch conclusions? Hold compiler version and input fixed. Compare trace off, a hash of each sampled state, and full state recording across fixture families with different live stack depths. If the slowdown is caused by serialization, holding executed instructions constant while increasing live stack depth should increase the gap. If dispatch dominates, the gap should track executed instructions more closely. Sampling may miss transient divergences. Publish both the overhead and the detection rate.

## Solutions

**Conditional trace.** Both literals occur in the emitted bytecode. With zero only the false arm runs. JZ consumes the test, branches to the false arm, and the result is 9. The variable-test fixture runs this branch and its opposite. `zero_branch` checks the exact closed example in Lean.

**Call isolation.** Keep the stack length after consuming the argument. That is the floor for the callee. An ADD at the floor signals underflow. On success, twice evaluates 4 plus 4 and leaves 8. After restoring the caller local, adding it gives 11. The supplied Python and Rust checks include an intentionally malformed callee and a valid caller that reads its own local after return. `isolated_call_preserves_caller` and `empty_stack_rejects_add` check the model properties.

**First divergent instruction.** ADD and SUB both leave one word. A stack-height assertion cannot detect this mutation. The first differing pre-state is at PC 3, but PC 2 executed the operation that produced it. Both interpreters and the tree predict 9 for the original; the mutant gives 5. The executable regression checks both the differing states and the reported PC. `repaired_add` computes the correct model result.

**Research rubric.** Use the same fixtures and verify equal results in all modes. Record raw times and trace bytes separately. Use different input orders across repetitions and report ties. A claim about detection needs injected faults whose differing states are known independently. Measurements from the trace-enabled harness alone cannot answer the question.

# Primary sources and evidence boundaries

The WebAssembly Core Specification 3.0 describes execution by stack instructions, labels and activations. Our text encoding and call-frame protocol are local to this project. Rust 1.87 documents wrapping addition on unsigned integers. Python 3.12 documents integer bitwise operations. Source links and the exact build commands are in the volume README. The retained evidence distinguishes compiler correctness in the structured Lean model, differential checks of executable bytecode and the proposed tracing experiment.
