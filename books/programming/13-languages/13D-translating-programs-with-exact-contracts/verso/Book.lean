import VersoManual
open Verso.Genre Manual

#doc (Manual) "Translating Programs With Exact Contracts" =>
%%%
authors := ["AItoBit"]
%%%

# When the right answer is to reject

Consider the expression that adds one to a million and then subtracts one. Its mathematical result is a million. Our language refuses it because its intermediate value is a million and one. That choice is part of the semantics. If an optimizer cancels the addition and subtraction, it silently changes a rejected program into an accepted program. This book defines a small signed arithmetic fragment, compiles it to a stack machine, and emits executable Rust from an OCaml frontend. It focuses on what a correctness argument must say about refusal as well as success. You need integer arithmetic, recursive syntax and elementary induction.

The source is prefix notation over a single input x, decimal integer literals, addition, subtraction and multiplication. The text grammar uses ASCII spaces as delimiters and accepts optional leading minus signs. The examples cap the input at 127 tokens. This limit is a resource validation policy and is separate from the arithmetic. All literals, the runtime input and every computed intermediate must lie in the inclusive range from minus one million to one million. The order is left child, right child, then parent. Rejection propagates to the complete program.

# Why bounded arithmetic simplifies the compiler

OCaml's Int64 operations have specified modular behavior. Rust offers checked operations as well as ordinary signed arithmetic. On the accepted operand range, both give the same exact operation before checking the smaller language range. A sum or difference of magnitudes at most a million has magnitude at most two million. A product has magnitude at most one trillion. This fits in a signed 64-bit word by a wide margin. With a wider language range this implication may fail. A rejection test applied after an overflowing target operation would then be too late.

The native evaluator checks both operands by construction before computing the parent. The OCaml evaluator does this recursively, and the Rust machine does it at each producer of a stack value. The OCaml code generator emits a range guard at each parent expression and validates literals while parsing. That makes the generated executable reject on a runtime input that would cause an intermediate to leave the range. A bare infix emitter would preserve ordinary examples and fail exactly on the intermediate-overflow witness.

# Build a compiler from the stack contract

An expression should place its value on top of an existing stack and leave the remaining stack untouched. A literal adds one value. An input read adds x. For a binary expression, compile its left child first, compile its right child next, and execute one binary instruction. That instruction pops the right operand first, then the left. For subtraction a reversal is observable. For addition alone the same defect can pass many tests.

A continuation is the code that follows the compiled expression. The compiler accepts the continuation as a parameter. It emits the next operation and passes it backward while compiling children. This avoids repeated concatenation of growing instruction lists. The operational semantics are an optional stack. Running an instruction that lacks operands or produces an invalid value returns failure. The continuation version of the theorem quantifies over arbitrary initial stacks and remaining programs, so nested expressions can use the same fact twice.

In the proof of `compile_correct`, literals and input reads immediately check and push their values. In the binary case use the left induction hypothesis with the compiled right side and operation still to run. If the left expression fails, both interpretations fail. If the left expression succeeds, the right induction hypothesis applies on top of the extended stack. Failure on the right also propagates. When both succeed, the instruction consumes them in source order, checks exactly the same mathematical result and calls the same continuation. This establishes both agreement on values and agreement on refusals for the defined model.

# Trace the executable translation

With source sub nine x and x equal to six, the left value is nine and the right value is six. The stack executes two pushes, then subtraction, and leaves three. The emitted Rust text computes the guarded infix counterpart. The harness compiles that text as a separate native executable and calls it with several inputs. A controlled mutation swaps emitted arguments for this expression. The affected fixture observes minus three. The test is sensitive to the order that makes subtraction different from addition.

For the intermediate-bound example, the parent's final mathematical value says nothing about whether its left child is defined. The guard rejects the left child before the subtraction. The harness checks error status, stdout and stderr for the direct OCaml evaluator, Rust stack implementation and the compiled output. The mathematical theorem proves the internal compiler over exact integers with a range guard. The harness separately checks that the two language ports and native compiler respect the fixture contracts. It does not verify Rust code generation, Rust or OCaml binaries, or the correctness of arbitrary compiler optimizations.

# Cost and limitations

For an expression of n nodes, parsing, direct evaluation and stack compilation each use O(n) operations apart from the length of the numeric tokens. Stack evaluation visits O(n) instructions. Intermediate storage is O(height) for a balanced evaluation shape and can reach O(n) for a sufficiently nested expression. The implementation bounds syntax independently of arithmetic. Compilation of generated Rust is an additional phase whose cost depends on that compiler. The lab records correspondence observations and includes no timing comparison between these phases.

The finite corpus covers boundary magnitudes, signed subtraction, squares near the bound, negative literals, invalid syntax and successful builds of several generated programs. Tests at small values alone would not exercise the arithmetic refusals. If you add division, you need a contract for zero denominators and negative quotient rounding. If you add an algebraic simplifier, preserve which syntax evaluates intermediates unless you strengthen the source contract with a proof that those intermediates are always within range.

# Lab and exercises

Run `bash code/check.sh` with OCaml, Rust 1.87.0, Python and Lean 4.19.0. Inspect the generated Rust expressions in `evidence/generated`. Each original generated program is compiled and used at multiple inputs. The deliberately changed specimen is confined to the test directory. Compare both final answers and exact refusal triples.

**Exercise A.** Trace sub nine x at x equal to six. Reverse the stack subtraction and predict how the comparison detects it.

**Exercise B.** Compare x squared at 1000 and 1001. Why does the second computation fit in the native word yet fail the source contract?

**Exercise C.** Explain why replacing subtract-one-after-add-one with the input changes behavior. Design a witness and name the safety premise that could justify the simplification.

**Exercise D.** State a condition under which an accepted product is exact in the native word. Compare it with the stricter language-level bound.

## Solutions

**A.** The expected value is three. The reversed order produces minus three. The harness creates that mutation and executes the affected generated binary. Lean proves `subtraction_witness` for the source model.

**B.** The first product is 1,000,000, exactly at the allowed boundary. The second is 1,002,001, representable on the machine but outside the language. Both are in the corpus. The model proves the first equality in `square_limit`, and `bound_characterization` gives the guard criterion.

**C.** At x equal to one million the addition is undefined under the language contract, whereas returning x is accepted. Prove the intermediate sum stays within range before rewriting. The runtime corpus and `rejected_middle` contain this witness. `compile_correct` propagates failure before resuming the continuation.

**D.** Each operand has magnitude at most a million, so the product magnitude is at most a trillion. `magnitude` proves that upper bound. Acceptance additionally requires the product magnitude to be at most a million. Keeping the two bounds separate is what licenses the implementation's machine arithmetic followed by the source guard.

# Research question

Can simple interval analysis prove enough intermediate bounds to remove guards on randomly generated arithmetic trees with restricted inputs? Build a separate validation corpus with both all-safe and partly unsafe intervals. Compare proposed guard removals against exhaustive input enumeration on a small interval. Exact equivalence on accepted outputs and refusals is the first metric. Count removed guards separately. A single wrongly accepted input falsifies the removal rule. A test over one corpus gives evidence about those expressions, while a structural proof would justify use on the entire defined grammar.

The archived primary sources distinguish modular OCaml arithmetic, Rust checked arithmetic and proof of compiler correctness over an explicit language semantics. The smaller model and executable correspondences here illustrate different obligations in one project.
