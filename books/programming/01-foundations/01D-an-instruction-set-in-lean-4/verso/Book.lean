import VersoManual

open Verso.Genre Manual

#doc (Manual) "An Instruction Set in Lean 4" =>
%%%
authors := ["AItoBit"]
%%%

01D · Define a small machine as an inductive relation, prove that a step has at most one result, and compare the traces from a separate C emulator.

# Two kinds of confidence

Imagine that an interpreter produces the correct register value for a short program, yet executes one instruction twice. A later instruction might overwrite the evidence. Final-result tests can miss this kind of defect. A step semantics gives us a more precise target. It explains which state is permitted immediately after each instruction.

You will specify the transitions in Lean, prove that those transitions agree with an executable model, and compare bounded traces from an independently written C loop. A proof covers every transition of the model, under its hypotheses. A trace comparison connects the reasoning to a real program on the chosen inputs. The value of the experiment depends on what the trace observes.

You need basic C, some familiarity with inductive types in Lean, and the ideas of a program counter and a load or store. The machine is the eight-instruction teaching ISA from 01U. Its state and rules are reviewed here. The project reuses that edition's executable Lean reference at the recorded revision and adds a relational layer, the C emulator and the comparison protocol.

# Chapter 1 · Specify a single transition

A state consists of a program counter, four sixteen-bit registers, a function from data addresses to words, and a halt flag. The program is a separate immutable array. The empty initial memory function returns zero. A fixture can give named addresses other starting values. The program counter counts instruction words. It can point beyond the end of the array just after a control transfer. In that case the next fetch fails if execution is attempted.

The top nibble of an instruction word selects MOVI, LOAD, ADD, ADDI, DEC, JNZ, STORE or HALT, in that order. Bits 11 through 10 select the first register. LOAD, ADD and STORE select a second register in bits 9 through 8 and require that the low byte be zero. DEC reserves all ten low bits, and HALT reserves its entire payload. MOVI reads an unsigned ten-bit literal, ADDI interprets the same field as signed, and JNZ uses it as an absolute instruction address. At opcodes eight and above the decoder has no operation.

MOVI, LOAD, ADD, ADDI and DEC replace one register. Arithmetic wraps modulo 65,536. STORE reads both operands from the state before stepping and changes exactly the addressed data cell. Most instructions advance the program counter by one. JNZ falls through if its condition register is zero and otherwise sets the counter to its argument. HALT advances the counter and sets the halt flag. The model distinguishes a successful halt instruction from attempting to step a state that is already halted.

The relation starts with an execution judgment for a decoded operation. It has one constructor per ordinary instruction and two for JNZ. A separate retirement rule requires that the machine be running, fetch an existing word, decode it successfully, and satisfy the judgment for that operation. There is no retirement rule for illegal opcodes or for misuse of reserved bits. The replay driver records faults with separate observations.

## Lab 1 · Keep the old register values long enough

Start with R0 equal to 17 and memory at 17 containing 3. Execute STORE R0, R0, then LOAD R0, R0. Give the address, stored value and new register value. Why is the intermediate memory event important even though the register does not change in the second transition?

Solution. The first operation reads both the address and value as 17 and writes 17 at address 17. The load then obtains 17 at that address, leaving R0 equal to 17. Before the store, the same load would have obtained 3. The C and Lean runners both exercise this same-register case. [`executeComplete`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L35) ties the relational STORE rule to the function update. [`storeIsObservable`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L103) checks an additional fixture with distinct address and value. The underlying model proves that other addresses remain unchanged.

# Chapter 2 · Prove determinism without counting examples

There are two directions to establish. Soundness says that when the function returns a new state, the relation allows that transition. Completeness says that if a transition is allowed, the function returns exactly its target. The naming here is relative to the executable function and the relation.

For decoded instructions, case analysis picks the corresponding execution rule. The branch case requires one extra split, on whether the old register is zero. In the reverse direction, inspect the constructor of the execution proof. Its premise about the branch simplifies the function to the constructor's target. This gives [`executeSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L21) and [`executeComplete`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L35).

Lift the argument to the retirement rule. A successful function step has determined that the flag indicated running, the program lookup produced a word, and the decoder yielded an operation. These observations supply the first three premises. The decoded-operation equivalence provides the fourth. Conversely, the rule's premises determine how each guard in the function simplifies. These are [`stepSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L50) and [`stepComplete`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L44).

Now assume two relation steps from the same source. Completeness gives the same function application equal to two option values. By transitivity those option values are equal. Injectivity of the constructor for present results then gives equality of the target states, including their memory functions. This proves at most one successor, even for programs absent from the corpus. It leaves open whether a successor exists.

Extend the result from one step to n steps. The zero-step rule preserves the source. At a successor length, both traces start with one step. Step determinism equates their intermediate states. The induction hypothesis then equates the remaining endpoints. This is [`boundedDeterminism`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L85). It applies when both relational traces have the stated length. It does not imply that a longer run exists.

## Lab 2 · Tell a stuck state from an ambiguous state

Consider an empty image at PC zero, a halted state with valid code remaining, and a zero condition register at a branch whose target is outside the image. Which can retire an instruction? Which can have two different successor states?

Solution. The empty image fails to fetch, and the halted state is quiescent even with valid code. The zero condition permits fall-through. Its unused branch target does not prevent retirement. A taken branch can retire to an out-of-bounds target, with a fault diagnosed on the next fetch. The fixture includes a missing fetch, the zero-branch scenario, and an invalid taken target. [`haltedQuiescent`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L69) and [`illegalQuiescent`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L75) rule out transitions with their stated premises. [`stepDeterminism`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L65) covers legal cases, and [`branchDisjoint`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L96) proves that the two branch conditions cannot both apply.

# Chapter 3 · Use a separate mechanism

The C emulator decodes fields with shifts and masks instead of division and remainder. Both paths follow the same word layout, but share neither a decoder implementation nor a compiler. C uses an indexed array of 65,536 data words. Lean uses a functional representation. C widens register arithmetic and explicitly converts back to `uint16_t`. Conversion to that unsigned type reduces the value modulo 65,536. An ADDI operand fits safely in a wider signed temporary before that conversion.

Mechanisms with the same intent can disagree because of language behavior. Relying on signed C overflow would introduce an operation outside the language's guarantees. Such a defect can evade testing under one optimization configuration and appear under another. The ordinary build uses GCC at optimization level two. A second build uses UndefinedBehaviorSanitizer and compares the entire corpus. This is an executed check for the recorded inputs, with no general claim about every C execution.

Each instruction uses constant work in C at the fixed word size. Each case also clears the data array once. For A addresses and t retired instructions, execution cost before emission is O(A + t), and principal working memory is O(A) plus the fixed-capacity program array. The Lean reference pays for a list lookup by PC and functional stores during later loads. A naive lookup can scan O(p) program entries. A memory read may consult O(m + w) entries after m initial cells and w stores. The experiment compares observable semantics and does not benchmark either implementation.

## Lab 3 · Derive reduction at the word boundary

Consider R0 equal to 65,535 and the instruction ADDI R0, 1. Derive the successor. Then start with R0 equal to zero, apply DEC followed by ADDI with field one, and show the resulting sequence.

Solution. The widened sum is 65,536 and its remainder modulo 65,536 is zero. DEC first produces 65,535 from zero, and ADDI returns it to zero. This is the carry fixture in both executables. [`moduloAtBoundary`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L107) checks the isolated ADDI transition. The original model checks the arithmetic for decrementing zero by adding 65,535 before reducing, which is equivalent to subtracting one modulo the word size.

# Chapter 4 · Compare traces at retirement boundaries

A fixture line has a case identifier, fuel, a colon-separated program, and initial memory cells of the form address equals value. A trace begins with a start row even if the first fetch fails. Every successful instruction records the post-step counter, all four registers, the halt flag and the store event when applicable. Fault and fuel rows are terminal observations. They repeat the current registers and PC without retiring an instruction. A halt on the last permitted step is still a halt.

Fuel is a property of the driver and does not mutate architectural state. One fixture deliberately jumps to itself. Its fuel record shows that the trace boundary was reached. A separate argument establishes that particular loop's behavior, since its repeating instruction leaves the nonzero condition unchanged and returns to its own address. A fuel result by itself does not establish nontermination.

The experiment covered 274 cases and 4,977 rows. There were 189 halts, 76 fuel stops, two fetch failures and seven unsuccessful decodes. Eighteen cases are hand-selected. The remaining 256 come from one published seed. Both streams matched byte-for-byte, including the independently predicted rows. The stored gzip file preserves the common stream losslessly. The corpus does not sample a population of deployed machines. A confidence interval for deployment conformance would require a distribution and a sampling plan that this test does not provide.

The trace omits untouched memory cells. With fixed initial memory and faithful store events it is sufficient to reconstruct expected memory. If a buggy implementation makes an invisible write while emitting the expected event, that trace does not reveal the write. A later load from the affected address or a full independent memory image can reveal it. A proof of refinement for all C executions would need a model of C and a representation invariant connecting the C loop to Lean. That proof remains outside this project.

## Lab 4 · Identify one wrong terminal observation

Suppose an interpreter logs the old PC at halt. Predict the actual halt row for a one-word program. Then give a branch fixture where a final register comparison could hide an incorrect PC.

Solution. HALT retires once, records PC one, and marks halted. An incorrect implementation could record PC zero with the same four registers. The independent test checks the full output row and [`pcIsPostStep`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01D-an-instruction-set-in-lean-4/lean/Relation.lean#L101) proves its PC and status projection. A fixed nonzero condition jumping back to the same branch gives a second example. The final condition register alone cannot reveal a wrong successor. The branch-forever fixture checks retirement count and PC explicitly.

# Reproduce and extend the evidence

Build C and Lean and compare both traces using the commands in the README. Regenerate the corpus before changing the fixture generator. A falsifiable follow-up is to claim that the observed trace detects all single-store implementation defects. Create a modified test interpreter that also writes an unobserved adjacent address but keeps emitting the specified store event. A matching trace for that run disproves the claim. Then add a later load from the affected address or a memory-image oracle and check which observation catches the defect. This tests the observation boundary rather than the determinism theorem.

# Primary references

[Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) describes inductive types and the proof kernel. [WG14 N1570](https://www.open-std.org/jtc1/sc22/wg14/www/docs/n1570.pdf) defines unsigned conversions and fixed-width aliases relevant to the C subset here. [RISC-V Unprivileged ISA, version 20260120](https://docs.riscv.org/reference/isa/v20260120/unpriv/rv32.html) provides a production example of programmer-visible state. The teaching machine is preserved at the [01U revision](https://github.com/AItoBit/programming-ai-cryptography-books/blob/24eb4429f5ef550962ebd315052f82b7f8a68848/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean).
