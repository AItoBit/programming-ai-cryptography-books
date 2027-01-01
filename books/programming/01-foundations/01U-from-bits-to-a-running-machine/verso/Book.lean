import VersoManual

open Verso.Genre Manual

#doc (Manual) "From Bits to a Running Machine" =>
%%%
authors := ["AItoBit"]
%%%

01U · Build a sixteen-bit computer you can operate with pencil and paper. Assemble a program, load its words, and explain all thirty rows of a running trace.

# What does the computer do next?

When you type an expression like 3 + 1 + 4 + 1 + 5, the answer looks like a single event. In a running machine there are many events. One instruction sets up a pointer, another reads a word, and another decides whether to return to the loop. The interesting question is what information is sufficient to determine the next event.

This project uses one program, four registers and a deliberately small instruction set. You'll write the program in assembly, inspect its binary representation and run it in an emulator. Along the way you will make a prediction before running code. By the end you should be able to explain a discrepancy in terms of an individual instruction and its addressed state.

You need basic Python, binary place value and arithmetic with negative integers. If hexadecimal is new, write a four-bit table from 0000 to 1111 and label its rows 0 through F. Four hexadecimal digits then describe a sixteen-bit word. Ordinary scientific calculators can help, but you should be able to interpret two adjacent hexadecimal digits as one byte without a calculator.

# Chapter 1 · Draw the machine

The registers R0 through R3 each hold one unsigned sixteen-bit word. Data memory has 65,536 word addresses. Reading an unwritten word gives zero. Program memory is a separate immutable array with up to 1,024 instruction words. The program counter, PC, selects a program word, so PC 3 means the fourth instruction. It does not mean byte offset 3. Finally, a Boolean status tells us whether the machine has halted. A snapshot contains PC, the four registers and the status. The underlying machine state also contains data memory.

A machine starts at PC zero with all registers zero. An external loader can supply initial memory. Fetch checks that the PC selects an existing instruction. Decode checks that the word has a defined operation and that its reserved bits are zero. Execute consults the old state and produces the next state. In the ordinary case the PC increases by one. A taken branch replaces that successor, and a halt records the successor PC and sets the status. Asking the emulator to step an already halted state is an error. A series of steps has a fuel limit so that an infinite program does not also make the lab process run forever.

Arithmetic on the registers is modulo 65,536. Incrementing 65,535 produces zero, and decrementing zero produces 65,535. There is no carry flag. In the abstract model, [`wordBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L93) proves the arithmetic result remains between zero and 65,535 because it is a remainder modulo a positive number. The modulo operation is explicit in Python because ordinary Python integers can grow. Play through the same operation with two-bit words modulo four if sixteen bits make the examples less intuitive.

This is a teaching instruction set. The official RISC-V base integer specification is an example of how a production ISA states register widths, encodings and instruction effects. This lab has its own registers, instruction words and rules. The assembly listings are executable through the bundled assembler and emulator.

# Chapter 2 · Give the bits a meaning

Every word begins with a four-bit opcode, at bits 15 through 12. Most instructions use bits 11 through 10 to locate a destination or condition register. A two-register instruction uses bits 9 through 8 for the second register and zeros in the low byte. Immediate and jump instructions use bits 9 through 0. The HALT encoding requires that the whole twelve-bit payload be zero.

```
opcode  mnemonic   effect
0       MOVI r,n   r = unsigned ten-bit literal
1       LOAD r,p   r = data memory at old p
2       ADD r,s    r = old r + old s, wrapped to a word
3       ADDI r,n   r = old r + signed ten-bit literal, wrapped
4       DEC r      r = old r - 1, wrapped; low ten bits zero
5       JNZ r,j    set PC to absolute word j if old r is nonzero
6       STORE r,p  data memory at old p = old r
7       HALT       advance PC and set halted
```

For an immediate field of 512 through 1,023, subtract 1,024 to recover the signed value. The range for ADDI is thus minus 512 through positive 511. MOVI instead uses the same ten bits as an unsigned integer. A field of 1,023 is a valid unsigned MOVI literal and also represents minus one in ADDI. The opcode chooses the interpretation. JNZ uses the field as an absolute word address independent of the PC. Encodings 8 through 15 have no meaning.

Assembly is an agreement about spelling. In this implementation source mnemonics and registers are lowercase, commas separate operands, comments start with a hash, and labels name the PC of the next instruction. The assembler collects labels before encoding operands, so a label can be used before it is defined. It diagnoses duplicate labels, immediate values outside the selected encoding, an unknown register, a jump outside the listed program and a missing operand. The raw binary path can still contain an out-of-program target, so the fetch guard is part of the emulator.

MOVI R1, 32 gives register field 1 and immediate 32, hence 0x0420. The file writes the low byte 0x20 followed by the high byte 0x04. Encoding gives the numbers their roles. Endianness only orders bytes in a file. With that separation it is straightforward to catch someone who treats the register as part of the opcode or supplies a big-endian file to the little-endian loader.

## Lab 1 · Encode and decode by hand

Encode ADD R0, R3 and JNZ R2, 3. Give their bytes in file order. Then explain why the word 0x2301 is rejected.

Solution. ADD starts with opcode 2, uses destination 0 in bits 11 through 10 and source 3 in bits 9 through 8. The word is 0x2300 and the bytes are 00 23. JNZ starts with opcode 5, uses register 2 and ends in absolute target 3, producing word 0x5803 and bytes 03 58. The low eight bits of ADD must be clear. 0x2301 sets a reserved bit. The complete assembler and decoder are in machine.py and the listing in sum5.asm contains both valid encodings. The exhaustive encoding test inspects all 65,536 words. Lean's [`moviFields`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L105) and [`addFields`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L113) state the register and immediate bounds that make their decompositions exact. [`unknownOrReserved`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L141) establishes representative invalid-word behavior.

# Chapter 3 · Execute a loop with a pencil

The five data words are 3, 1, 4, 1 and 5, stored at addresses 32 through 36. The initialization puts zero in R0, 32 in R1, and five in R2. Each iteration loads the word at the old R1 into R3, adds R3 to R0, advances R1, decrements R2 and jumps back if R2 remains nonzero.

```
movi r0, 0
movi r1, 32
movi r2, 5
loop:
load r3, r1
add r0, r3
addi r1, 1
dec r2
jnz r2, loop
halt
```

After setup the state is at PC 3 with registers (0, 32, 5, 0). The first load changes only the final register, yielding PC 4 with (0, 32, 5, 3). Addition makes the first register 3, increment makes the pointer 33, and decrement leaves four entries. Because four is nonzero, the branch returns to PC 3. Notice that this branch compares the counter after the decrement. Comparing the pre-decrement counter would make the final iteration's branch take an extra trip.

At each loop entry, after k complete iterations, R1 points at address 32 + k, R2 contains 5 minus k, and R0 contains the sum of the first k entries reduced modulo 65,536. The initialization establishes this for k equal to zero. Load observes the entry at 32 + k. Adding it extends the prefix sum. A modular sum remains the same if the old partial sum was already reduced, which is the arithmetic step proved by [`accumulateFormula`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L99). Advancing and decrementing compute the next pointer and count. After five iterations the counter is zero and the branch takes its fall-through. This argument applies when the initial data are at the specified consecutive addresses and no step changes them.

The checkpoints immediately after the five branches are as follows. PC becomes 8 on the final branch. HALT then leaves PC at 9 and sets the halted flag.

```
step   PC   R0   R1   R2   R3
   8    3    3   33    4    3
  13    3    4   34    3    1
  18    3    8   35    2    4
  23    3    9   36    1    1
  28    8   14   37    0    5
```

The data directory contains all thirty hand-computed rows and a separate CSV produced by the Python CLI. The comparison checks each of the four registers, the PC and the halted flag at every row. The Lean proof [`completeTrace`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L165) compares every row of the same table with a decoded execution of the nine machine words. [`branchZero`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L126) and [`branchTaken`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L129) establish the two successor choices under their explicit register hypotheses.

## Lab 2 · Locate one bad transition

Use the first two branch checkpoints to derive the state immediately after the second load and after the second add. Predict how the trace changes if ADD mistakenly reads R1 as its source. Give the least fuel that finishes the original program.

Solution. The second load brings 1 into R3 and makes PC 4 with registers (3, 33, 4, 1). The second add makes PC 5 with (4, 33, 4, 1). If ADD uses R1, the first mismatch is already step 5, where R0 would be 32 instead of 3. There are three setup instructions, five runs of five instructions, and a halt, for 29 retired instructions. The full listing and comparison code are the solution in sum5.asm and `test_machine.py`. In Lean, [`completeTrace`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L165) establishes success at 29 and [`exactFuel`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L167) gives failure at 28.

# Chapter 4 · Extend the program without changing its meaning

Suppose the next program reads an output from memory rather than a register. Day-to-day engineering work often changes an output interface while retaining the mathematics. One instruction suffices here. At control exit R1 points just after the inputs, so the sum can be stored there with STORE R0, R1.

The sparse memory mapping in Python represents unwritten locations implicitly. STORE copies the mapping before changing one entry so that past snapshots continue to describe the past. With m explicitly stored locations, a store in this teaching implementation takes O(m) time and space for the copy. Normal instructions take constant work after fetching and decoding, with a fixed register count and average constant lookup time for LOAD. Keeping every snapshot needs O(t) snapshot references for a t-step trace, plus saved data mappings for each store. For a run with no stores the initial data map is shared, including in the supplied loop.

An execution budget is a testing boundary. It tells you a program failed to halt within that many steps. It does not prove nontermination for arbitrary code. For the two-instruction fuel.asm, we can reason separately: the first instruction sets R2 to one, and the branch keeps returning to the same instruction while R2 stays one. That state is a fixed point of its step. Lean proves determinism of the emulator relation by noting that a single function call cannot simultaneously return two distinct states. This does not assert that all programs halt.

## Lab 3 · Store a result and check its neighbors

Modify the sum program to write the result at address 37. Which address must stay unchanged and how much fuel is required? Check a snapshot from before the store as well.

Solution. Place STORE R0, R1 between the branch and halt. At the end, address 37 contains 14 and address 36 still contains 5. The program takes 30 instructions. The initial snapshot still has no entry for 37. The assembly solution is `store_sum.asm` and `test_exercises` checks the changed and unchanged locations and the input snapshot. In Lean, [`storedResult`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L174) checks both addresses at the end, while [`storeAt`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L132) and [`storeElsewhere`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L135) give the exact effect on memory in the abstract model.

## Lab 4 · Exercise a boundary and a nonterminating program

Use DEC R0 and ADDI R1, -1 from zero, then ADDI R0, 1. What is left in R0 and R1? Run the supplied fuel example with a budget of 12 and explain the result.

Solution. The first decrement gives 65,535 in R0. The signed immediate sets R1 to 65,535, and the increment wraps R0 to zero. The executable assembly solution is wrap.asm. The constant nonzero condition in fuel.asm keeps the branch in place. The test suite expects a fuel error at 12, rather than a false success state. [`wrapBoundary`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L138), [`wrapProgram`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L179) and [`loopFuel`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01U-from-bits-to-a-running-machine/lean/Machine.lean#L177) check the literal arithmetic, the instruction trace and the bounded loop failure respectively.

# Chapter 5 · Decide what your evidence establishes

The tests exercised all raw word encodings, including high opcodes and reserved-field cases. There were 12,341 canonical words. Three opcode families each allow four register fields times 1,024 immediates, three use two four-way fields, DEC has four forms, and HALT has one. This structural count is independent of the decoder traversal. It does not count valid programs, since raw branch targets can still be outside a particular program.

The initial trace matched every hand entry. Two boundary vectors and 200 seeded random vectors compared final register tuples with a separate modular-sum reference. These are exact state comparisons, with no timing measurements or statistical accuracy claims. The Lean model proves arithmetic and selected architectural properties and checks the complete fixed trace in the kernel. The tests compare the Python and mathematical expectations on named cases. A proof that the Python parser and emulator implement the Lean model on every input would additionally require connecting their representations and transitions.

A falsifiable next experiment is exhaustive transition agreement for a smaller machine. Reduce the registers to two bits and define the finite program and memory limits in advance. Enumerate states and compare an independent interpreter with the reference next-state model. Save the first divergent state, even if the two interpreters later reach the same answer. A single counterexample refutes equivalence on that finite model. Whether any resulting conclusion transfers to this machine depends on exactly which operations and bounds the smaller model preserves.

# Reproduce the edition

The assembler and emulator run with Python 3.12.16 and the standard library. Assemble sum5.asm, run the binary with inputs.txt, and compare the trace to `expected_hand.csv`. The README gives commands for all assembly exercises, the unit suite, the Lean library, and the pinned Verso project. The evidence directory preserves interpreter and architecture versions, the audit output and the edition hashes.

# Primary references

[Python 3.12 integer bit operations](https://docs.python.org/3.12/library/stdtypes.html#bitwise-operations-on-integer-types) documents the host shift and mask operators. [Python 3.12 struct](https://docs.python.org/3.12/library/struct.html) specifies the ordered two-byte representation. [RISC-V Unprivileged ISA 20260120, RV32I](https://docs.riscv.org/reference/isa/v20260120/unpriv/rv32.html) shows how a production ISA specifies its programmer-visible state. [Lean 4.19 language reference](https://lean-lang.org/doc/reference/4.19.0/) documents the logic and proof toolchain.
