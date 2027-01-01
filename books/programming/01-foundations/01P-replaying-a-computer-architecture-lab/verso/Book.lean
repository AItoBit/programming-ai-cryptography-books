import VersoManual

open Verso.Genre Manual

#doc (Manual) "Replaying a Computer Architecture Lab" =>
%%%
authors := ["AItoBit"]
%%%

01P · Draft. The complete simulator comparison is recorded. The physical RISC-V board run and its hardware counter collection are pending.

# Same bytes, different instruments

A RISC-V lab report says that one run took 26 steps. On a physical board another report lists 94 cycles. These could both be accurate statements about the same program. The first might count executed guest instructions in a selected address range. The second might count a hardware clock across that range and several measurement instructions. Before comparing the values, determine what each instrument observed.

In this project you will build the same RV64I corpus once, run it through two independent simulators and prepare a physical-board replay. The records have separate columns for architectural observations, scoped guest events and measurements that only the board can provide. The simulator comparison is complete for the included corpus. This edition is a draft because the board run still needs a physical device.

Prerequisites are integer registers, conditional branches, basic C and Python, and enough shell practice to build and execute a binary. The Linux guest programs have their own entry point and no target system-library dependency. The board needs an authorized account on a physical Linux RV64 system able to execute these static user-mode ELF programs. The optional hardware counter binaries require user-mode access to the appropriate RISC-V counters.

# Chapter 1 · Freeze the artifact and boundaries

The corpus has three small programs assembled and linked from one source. Each uses a register as an array pointer, a loop counter initialized to five and a sum register. The loop loads one word, adds it, advances the pointer by eight bytes, decrements the count, and branches if that count remains nonzero. After the loop one subtraction recovers the sum before its final addition, modulo the word size.

The first case sums 3, 1, 4, 1 and 5. The second starts at the largest unsigned word and adds one followed by four zeros. The third starts with accumulator nine, replaces the first data word with nine, and then sums. The chosen observations are final sum, preceding sum, remaining count and final loaded word. The binary record encodes those four values as little-endian unsigned sixty-four-bit words, followed by two counter fields.

The work region begins at the label before the optional store and ends immediately before the reporting or counter reads. The Python comparison uses the symbol table to count guest PCs in that half-open interval. The setup code, write syscall and exit syscall are outside the interval. Keep the bound with the trace. Merely retaining a count without its scope makes replication ambiguous, particularly when the binary layout moves after a rebuild.

The project records ELF digests for both configurations. The normal binary has no CSR reads. The optional instrumented binary samples the counters on each side of the same work region. Its different byte hash is expected. You can compare the first four observation fields across both versions before comparing any instrumentation outputs. Instructions are limited to those the recording tools claim to handle.

## Lab 1 · Calculate the exact reference

Predict the output tuple for the three cases before running a simulator. Explain why preceding sum can be recovered by subtraction in the word model.

Solution. The three tuples are (14, 9, 0, 5), (0, 0, 0, 0) and (29, 24, 0, 5). In the second case the very first addition wraps from the maximum word to zero. In the third case the first load must see the stored nine at the original pointer. Subtracting the last loaded word reverses a single modular addition. The C reference and Python replay both check these tuples. [`wrappedSum`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01P-replaying-a-computer-architecture-lab/lean/Replay.lean#L30) proves the arithmetic accumulation rule, while [`zeroCase`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01P-replaying-a-computer-architecture-lab/lean/Replay.lean#L45), [`wrapCase`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01P-replaying-a-computer-architecture-lab/lean/Replay.lean#L48) and [`storeCase`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01P-replaying-a-computer-architecture-lab/lean/Replay.lean#L51) check the stated records in Lean.

# Chapter 2 · Replay one artifact through two instruments

GNU Binutils 2.44 assembles the RV64I source and links a static ELF. QEMU Linux-user mode runs the ELF and handles the two Linux system calls made by the binary. Its diagnostic tracing is configured so that each translation block in the log contains one guest instruction and chaining is disabled. In this controlled configuration the trace keeps the PC of every guest step in the small region. A dump of translated blocks without this configuration may count groups or translations instead of their individual dynamic instruction events.

The independent Python interpreter loads the ELF program headers, maps the bytes and starts at the ELF entry. It directly decodes the supported RV64I subset from the same machine words and models the two relevant write and exit syscall forms. It also records each starting PC in the region. It has fuel and element bounds and rejects instructions it does not implement. It does not emulate arbitrary Linux programs or privileged execution. Those restrictions are a deliberate way to keep the independent reference inspectable.

The C reference never executes the machine code. It determines expected output tuples by operating on the workload arrays and computes a structural count from the loop shape. This gives a third comparison for the declared observation. A matching pair of simulators could still share an incorrect assumption about the problem. Checking the simple C-derived result gives an independent cross-check on the intended workloads.

The simulator runs agreed on all selected state and on each entry in the in-region PC sequences. Counts per case were 26, 26 and 27 in both simulators, for 79 events in each. The per-case event difference was zero. The matrix has separate columns for event difference and state agreement. Neither simulator count is a physical-board cycle count, and we did not use QEMU trace logging to estimate elapsed time.

## Lab 2 · Count retired work without counting a harness

Predict the number of work-region instructions for each case. Explain what effect a different measurement interval would have if a reader included the report setup and syscalls.

Solution. Each case has five loop iterations with five instructions each, plus the subtraction. The third adds one store for 27. The other two each have 26. Starting before initialization and ending after exit would count the setup and syscalls too. Changing the count scope does not by itself imply any state mismatch. The delivered C reference, the two Python trace readers and [`regionFormula`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01P-replaying-a-computer-architecture-lab/lean/Replay.lean#L41) implement the calculation. It assumes a completed loop with the specified instruction body and the selected region boundary.

# Chapter 3 · Compare control flow and state separately

The two simulators use different execution strategies. QEMU translates guest instructions, while the Python interpreter explicitly manipulates registers and a byte mapping. The same count could still hide a change in branch direction if a wrong path had the same number of steps. We compare the entire ordered in-region PC sequence rather than just the aggregate. We compare the state fields independently because an arithmetic operation can corrupt a value without changing the path.

Instrumented logging and this byte-level interpreter are meant for small exact experiments. Each execution has linear work in the number of dynamic instructions, aside from initialization and tooling overhead. Storing every PC takes linear trace space. The observation record itself has constant size. None of these complexity statements predicts seconds, throughput on a larger corpus, branch predictor behavior or cache traffic.

The checker fails on an incorrect output tuple and on a missing or nonmatching PC sequence. A deliberately altered state field was rejected. The board parser was also exercised using emulator-generated data so the binary protocol is tested. Emulated CSR data from that smoke test are excluded from the physical measurement record.

## Lab 3 · Find two misleading equivalences

Give an example with the same count and different state, then describe a change that would preserve the reported state and add one dynamic instruction. Which checks detect each?

Solution. Cases zero and one both have 26 observed events but different sums. The state comparison catches that difference. Alternatively, start with a first word equal to the starting accumulator and insert a store of that same accumulator into that cell before the loop. The selected state is unchanged but the scoped count increases by one. The PC and count comparisons catch it. [`equalCountsCanHideState`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01P-replaying-a-computer-architecture-lab/lean/Replay.lean#L64) and [`stateDoesNotFixCounter`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01P-replaying-a-computer-architecture-lab/lean/Replay.lean#L59) prove the examples in the abstract workload model. The replay script checks both dimensions independently.

# Chapter 4 · Ship a board-ready protocol and an honest gap

On a physical RV64 Linux board, record the actual model and revision, the kernel, and the checksum of every ELF. Run the ordinary ELF fixtures first. They produce the same observation format without measuring hardware counters. Only then try the instrumented builds with user-mode Zicntr access. Some Linux or firmware configurations restrict CSR reads. If reading one traps or the board exposes no applicable counter access, retain the successful state observations and record the missing counter separately.

The instrumented build brackets the work with RDINSTRET and RDCYCLE. The raw differences can include counter-read effects and system interference. They should be reproduced using a calibration variant around an empty region and repeated runs of the workload, with frequency policy, board model and operating conditions recorded. The two intervals are slightly different because the instructions that read the counters cannot execute simultaneously. Board cycle results and architectural instruction counts have distinct units and scopes. Report them as separate observations even if their numbers happen to be close.

The examined corpus is deterministic and intentionally small. Equality across two simulated execution models is not a statistically sampled claim about arbitrary RV64 programs. Board measurements introduce noise, counter access policy and implementation differences. There are no physical-board observations in the current edition. The only external requirement for this experiment is authorized access to a physical board supporting Linux RV64 execution and the requested measurement interface.

## Lab 4 · State a replication claim that could be wrong

Design a test to distinguish a counting-boundary error from an execution mismatch when an additional instrumented instruction is introduced before the work region.

Solution. Compare ordinary output tuples and the normalized in-region PC sequences first. Keep the newly added instruction outside the label interval and use symbol-relative PCs if ELF addresses changed. If the sequence and state are unchanged but the measured CSR interval crosses the new instruction, a counter delta can be explained by instrumentation scope. If an in-region PC or output changes, examine the first divergent transition. Save both ELF hashes, scope labels, raw board records, repeated counter observations and tool versions. The provided board scripts preserve raw records and reject an incorrect observation before reporting counter values.

# Reproduce the draft

The README records the build, simulator replay and board commands. The checked Lean library proves modular sums, structural counts and the independence examples. It does not verify the ELF parser, the QEMU engine or a particular board. See evidence for the local proof audit, version record, artifact hashes and simulator observations.

# Primary references

[RISC-V ISA, RV64I, version 20260120](https://docs.riscv.org/reference/isa/v20260120/unpriv/rv64.html) describes the architectural state used here. [RISC-V Zicntr](https://docs.riscv.org/reference/isa/v20260120/unpriv/counters.html) defines the optional counter interface. [QEMU 10.0 user-mode documentation](https://github.com/qemu/qemu/blob/v10.0.0/docs/user/main.rst) documents user-mode execution. [GNU Binutils 2.44 assembler](https://sources.debian.org/src/binutils/2.44-3/gas/doc/c-riscv.texi/) describes RISC-V assembly options. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proof language.
