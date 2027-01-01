import VersoManual
open Verso.Genre Manual

#doc (Manual) "Reproducing Compiler Speedups" =>
%%%
authors := ["AItoBit"]
%%%

# What moved when the benchmark got faster?

A loop runs faster after a toolchain upgrade. The machine changed too. It is tempting to credit the compiler, but both explanations fit the original experiment. In this book, you build a small loop suite with GCC and LLVM, keep the driver and processor allocation constant, and archive the assembly you actually ran. The deliverable is a comparison you can repeat and inspect. It includes a positive opportunity for vectorization, a genuine recurrence, and a memory access pattern that can challenge simple throughput predictions. You need C loops, elementary computer architecture and enough Python to read CSV files.

A compiler comparison is an experiment on binaries with a stated target. A hardware comparison is an experiment on those binaries across processors. Change only the first factor to make a within-host comparison. When a second authorized machine is available, repeat with an identical target and executable set, collect a new block of measurements, and compare compiler contrasts between hosts. This edition records one host and leaves the cross-host contrast unmeasured.

# Three loop families with testable contracts

The affine loop maps each unsigned input word to five times the word plus nine, reduced modulo the 32-bit word range. For input 7 the expected result is 44. Each result depends on one input at the same position. Under the disjoint-array contract, any legal grouping of independent iterations gives the same sequence. The prefix loop also visits the array in order, but an output is the sum of all inputs through that index. Feeding it the largest word followed by 2 produces the largest word followed by 1. Widening the arithmetic is fine only if you still write the correct modular prefix.

The third loop gathers words from an index array. For input `[4, 7]` and indices `[1, 0, 1]`, the results are `[7, 4, 7]`. Duplicate indices are legal. An index equal to the length is outside the contract. The driver generates indices modulo the length, so checking the length at admission matters. It allocates disjoint arrays for each input and output. The executable rejects an empty workload because the index generator would divide by zero. In a library that permits aliased input and output, the restrict-qualified source needs a different correctness argument or a different implementation.

For all three loops, time is linear in the number of words at the source level. They differ in dependencies, access patterns and likely costs. The affine loop reads and writes consecutive locations and has no carry. The simple prefix loop propagates a dependent carry. A parallel scan can restructure that dependency, but neither the source nor the proof asserts that a particular compiler does so. Gather reads contiguous indices and may access data far apart. Its logical traffic does not determine cache misses.

# Give both compilers the same job

The suite pins GCC 13.3.0 and Clang 18.1.3, a common x86-64-v2 target and generic tuning. It compiles the driver once and links the same driver object with each loop object. It disables link-time optimization. That matters because cross-unit inlining could change the loop call boundaries or destroy the measurement. The driver allocates inputs and runs a warm-up outside the clock interval. Each process validates all result words with an independent scalar computation. Python independently reconstructs a digest of the expected output. The digest is useful for comparing runs, while the full comparison catches defects a digest alone could miss.

Build four loop objects. Use each compiler's normal optimization in one variant and disable loop and SLP vectorizers in the other. These controls give two distinct comparisons. GCC versus LLVM at normal optimization compares a bundle of compiler choices. Vectorizers on versus off within one compiler narrows the question, although it can also change later compiler decisions. Both controls keep the driver, data, target, flags with equivalent meaning, and measurement code fixed.

The source is compiled to assembly. That actual text is assembled into the four tested objects. Inspect the assembly under each function label and compare vectorizer remarks. Look for a vector loop, a tail, and whether the gather is scalar or vectorized. An optimization remark by itself does not establish a speedup. If a low-level instruction appears only in startup or a branch skipped on your input, it cannot explain a timing difference for that input. Odd workloads make it possible to exercise the scalar tail when a vector body exists.

# Pair the observations

Each block times all four variants with the same process affinity and input specification. Rotate and reverse variant order across blocks. Record elapsed nanoseconds for the batch and divide by its repetitions. The ratio we report is GCC time divided by LLVM time, so a ratio greater than one favors LLVM. Keep ratios paired by block before taking their median. Dividing separate medians can pair times from different environmental conditions. The sample range describes dispersion in this one run. It does not provide an uncertainty interval over machines or operating systems.

The compiler contrast is conditional on the observed host. A shared additive time offset would cancel in a difference, as `shared_additive_offset_cancels` proves over integers. Real systems can violate that simplifying assumption. A host-specific memory bottleneck, for example, can affect one generated schedule more than the other. Within-host pairing controls which hardware ran the code. It does not assume that changing hardware leaves the compiler contrast unchanged.

Warm-up reduces some cold-path effects but does not force a steady frequency or remove interference from the virtual machine monitor. CPU affinity restricts migration among visible CPUs. It does not reserve a physical core. When interpreting small differences, compare their direction with the pair range and the assembly. Report an uncertain ordering when results cross one. Preserve a slow vectorized result and investigate its mechanism under the same validation criteria.

# Formal scope

`affine_split` proves that splitting the independent affine loop and concatenating its output preserves exact modular results. `scan_split` shows the corresponding prefix decomposition needs the final carry from the first block. In its induction step, both sides first emit the same head output. The updated carry satisfies the same hypothesis for the remaining words. Starting the second block at zero would lose that information. The checked gather model returns no result for an invalid index. A compiled equality in Lean is about these defined functions. The C output comparisons separately check a finite corpus. Neither proves that every compiler transformation preserves semantics.

# Rebuild and inspect

Run `bash code/check.sh` with both toolchains and Python 3.12 on an x86-64 Linux host that supports the fixed target. The reproducibility record includes the actual command lines, compiler binary and source digests, processor model and affinity, vectorizer remarks, input corpus, raw pairs and summary. Read `evidence/summary.csv` beside the assemblies. Retain the individual records if you update compilers. Re-running with different versions constitutes a new experiment, even if the source remains identical.

## Exercises

**Find the tail.** Predict what happens if the machine processes groups of four words in the affine loop and gets length 31. Which parts can use vectors? What must hold for a vector store at the end?

**Restore the carry.** Split the prefix input `[largest word, 2]` into two blocks. Predict the result with a fresh carry and with the true carry. Which dependency prevents reuse of the affine proof?

**Compare like with like.** Suppose paired times for GCC are 10 and 40 nanoseconds and for LLVM 5 and 50. Report the range of paired ratios and their median. Would a claim of consistent improvement survive?

**Research question.** Is the longest gather dominated by instruction overhead or memory locality? Keep the index multiset fixed and permute indices by cache-line groups. If locality is important, speed and hardware-counter patterns should change even with the same compiler and logical traffic. If the overhead dominates, test a contiguous control with a matched number of reads. Keep correctness validation and avoid retuning variants after seeing only one host.

## Solutions

**Tail.** Seven full groups contain 28 words. Three words remain. A scalar epilogue, masked operation or sufficiently padded and authorized memory access can handle them. A full-width store into a 31-word allocation is invalid. The odd sizes in `data/cases.csv` are exercised by all four binaries. `affine_split` justifies computing groups independently, with a separate memory-bound assumption.

**Carry.** With a fresh second carry the result is `[largest word, 2]`. With the previous carry and wrapping addition it is `[largest word, 1]`. The first numeric prefix influences the next block. Run the prefix case in the suite and inspect `small_cases` and `scan_split`.

**Comparison.** Pair ratios are 2 and 0.8, with median 1.4. The directions disagree. The Python summarizer computes these paired ratios for the actual data and preserves their range. The additive cancellation lemma is used only under its stated model.

**Research rubric.** Save both experiment orders, executable hashes, raw counters and any unsupported event. Compare ratios within one hardware block at a time. The argument is stronger if conclusion changes follow observed locality changes within a single emitted binary. If the effect disappears when process order is reversed, the experiment has exposed an order confound.

# Related primary work and limitations

Callahan, Dongarra and Levine's 1988 loop suite illustrates why vectorization needs multiple dependence patterns. LLVM's Loop and SLP vectorizer notes and GCC's optimization options define the diagnostics and switch families used here. This project uses a small original integer corpus with complete result checks. It does not inherit other suites' floating-point tolerances or claim their coverage. The observed results, their uncertainty and the exact experiment manifest are in the volume's evidence directory.
