import VersoManual

open Verso.Genre Manual

#doc (Manual) "Can a Program Carry Its Energy Budget?" =>
%%%
authors := ["AItoBit"]
%%%

01F · Draft. The exact abstract certificate is implemented and proved. A paired host CPU timing experiment is complete. The physical-board energy experiment is pending.

# What does a cost certificate certify?

A controller asks whether a short program will fit in an energy budget. The program arrives with a checked certificate that it takes two million steps. Can the controller use that number in its decision? It can bind the number to a machine model. It still needs a justified conversion from those steps to the physical resource it wants to bound.

The project builds a tiny language with checked cost annotations and an executable interpreter in Rust. Lean proves that the checker certifies the exact number of abstract ticks. A paired experiment runs programs with the same certified ticks but changes the order in which they touch memory. You will see elapsed CPU time vary while the tick count remains fixed. The book then turns this comparison into a protocol for physical-board energy measurement. Microjoule columns stay empty until a real, authorized sensor is available.

You should know Rust enums and recursion, and be able to read a simple induction proof. Work through the cost rules before using the meter. A valid certificate can be checked and exercised with no sensor, paid service or special device.

# Chapter 1 · Give the language a small operational budget

The machine has an unsigned accumulator, a cursor and an array of 1,048,576 unsigned words. It starts with accumulator and cursor zero and every array entry equal to one. Add changes the accumulator modulo the word size. Touch advances the cursor by a stride modulo the array length and increments that cell modulo the word size. Sequence runs its children in order. Repeat runs a specified number of copies of its body. The count is an input literal, so the language has no unbounded loop.

We allocate one tick to Add, one to Touch, and one unit of loop control per entered iteration. Sequence contributes no separate cost. Under this contract the cost of two children in sequence is their sum. Repeating body B n times costs n multiplied by one plus the cost of B. A zero-count loop costs zero even though the input tree still contains its body. These ticks describe the idealized language. They have no calibrated physical units.

The file format is a prefix tree, one node per line. Every node carries its own claimed cost. A sequential node has two following subtrees. Repeat has one. The Rust checker first validates the child claims, then reconstructs the parent value. It also checks arithmetic overflow, the memory stride, nesting depth, file size and a cap of eight million ticks per subtree. The cap is a runtime resource policy. A subtree can have a mathematically exact certificate and still exceed that runtime budget.

```
seq 9
repeat 4 8
add 3 1
touch 1 1
```

The nested example performs four accumulator increments, each of cost one, and four loop entries with another tick each. The last touch consumes the ninth tick. The reachable state has accumulator 12, cursor 1, and that memory cell increased from one to two. Observing the resulting state is distinct from interpreting the certificate tree.

## Lab 1 · Check the certificate without executing it

Decode the nested example by hand. Identify every claimed tick count and show why a tree with root claim two and children claiming zero for Add and two for Touch cannot pass.

Solution. Add has cost one. Repeat contributes four times two, so its claim eight is correct. Touch contributes one. The sequence claim must be nine. In the bad tree the arithmetic at the root agrees with its child claims, but those claims contradict both leaf costs. The Rust test rejects the invalid tree and accepts the nested fixture. In Lean, [`nestedFixture`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L106) checks the accepted example and [`hiddenLocalLieRejected`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L110) checks the invalid one. A zero-count repeat still checks its child's certificate so invalid subtrees cannot hide inside it.

# Chapter 2 · Prove the number that the checker returns

The model contains two independent descriptions of the tick count. The cost function computes directly from syntax. The evaluator moves through machine states, incrementing the count as it executes. Show that these descriptions coincide. The Add and Touch cases each emit one tick. A sequence first runs its left child, then applies the right child's induction hypothesis at the intermediate state. The tick count of the second child cannot depend on that state because there are no data-dependent branches.

For repeat, the inner induction is over the number of iterations. At zero, the evaluator returns the original state and zero ticks. One more iteration contributes one control tick plus the body's fixed charge, and the induction hypothesis gives the remaining amount. The sum factors into the number stated in the static rule. [`loopCost`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L43) and [`evalCost`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L51) establish the arithmetic result for arbitrary initial states in the model.

A separate structural induction proves that a valid annotated tree's root claim agrees with the cost of the erased syntax. The leaf checks establish that each cost equals one. The child hypotheses justify the sequence and repeat arithmetic. Combining the two proofs gives [`certificateSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L90): if the abstract checker accepts a certificate, evaluating its program takes exactly the claimed ticks. The theorem does not need a scheduled CPU clock or a hardware performance counter. Its quantifiers range over abstract program states and valid annotations.

The Rust implementation enforces fixed-width limits and also records an execution count. The local tests compare actual accepted and rejected cases and check execution results. The Lean library proves the model and its annotation contract. It does not translate Rust to Lean or certify the compiler. The measured interpreter may dispatch or optimize operations in a way that matters for CPU time while preserving the model result.

## Lab 2 · Bound memory changes and wraparound

Let the cursor be the last array index. Apply a touch with stride one. Which cell changes? Then calculate the result of Add one when the accumulator is already at the largest unsigned sixty-four-bit word.

Solution. Adding one to the cursor and reducing it modulo the array length selects zero. Only that array cell changes. Adding one to the accumulator wraps it to zero. The Rust tests exercise nested memory effects and the unsigned wrap boundary. [`cursorInBounds`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L94) establishes the cursor invariant for every stride admitted by the mathematical model. [`otherCellUntouched`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L97) proves that a touch leaves any other cell unchanged under its explicit inequality hypothesis.

# Chapter 3 · Keep the tick count, change the memory path

The paired workloads use the same loop count and same node kinds. Only the Touch stride changes. Variant A walks through consecutive words. Variant B advances by 4,097 words on each touch. Both strides are odd and the array length is a power of two, so each visits every cell once. In particular, 4,097 has multiplicative inverse 1,044,481 modulo 1,048,576, which Lean checks in [`stridedHasInverse`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L104). An inverse means multiplying the step number by the stride is injective modulo the array length. Thus the final memory checksum and cursor agree, but the order of accesses does not.

Both variants have 2,097,152 ticks. The test ran 31 pairs and then repeated the same campaign in a fresh process. Pair order alternated A then B and B then A. The host CPU was an AMD EPYC 9V45 under Linux x86-64. Each interpreter initialized its 8 MiB array before the timed interval. The checksum was calculated afterward. Rust Instant captured elapsed host time for the loop. There is no energy sensor in this dataset. Time and energy are distinct quantities even on the same machine.

The first campaign's median paired ratio B over A was 1.068, with a range from 0.787 to 1.634. B took longer in 22 of 31 pairs. In the repeat the median ratio was 1.298, with a range from 0.833 to 5.689, and B took longer in 30 of 31 pairs. These are descriptive statistics from the recorded trials. They are not an estimate of universal performance or a decomposition into cache effects, scheduling and frequency. The two campaigns use the same certificate counts but have visibly different timing distributions.

The validation walk takes O(s) time and O(d) stack for a source tree of s nodes and depth d. Execution work for a nonempty tree and its repetitions is bounded by the number of visited nodes and loop iterations. Sequence nodes add traversal work even though our tick model assigns them no charge. Working memory contains the fixed array and stack frames. These facts explain why the language budget can be exact under its own rules without providing an exact count of CPU instructions.

## Lab 3 · Interpret a resource mismatch

If both workloads claim the same exact tick count and the measured host durations differ, which statement does that challenge? You are given a B-over-A ratio of 0.83 in one pair. Does that invalidate the certificate or settle which memory traversal is faster?

Solution. A differing duration challenges the use of tick count alone as an exact predictor of elapsed time. Neither the equal-count theorem nor the interpreter count predicts that ratio. Individual pairs occasionally favored B, and the range and repeat prevent treating a single ratio as a general performance ordering. [`equalFixtureTicks`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L100) checks both certificates. The Rust runner and Python comparator record exact state and timing separately, with empty energy fields for the actual CPU campaigns.

# Chapter 4 · Turn a timer experiment into an energy experiment

Pick a measurement domain that answers the intended question. A board-input meter includes the power of components outside the CPU. A CPU package counter omits components beyond its domain. Record device model, firmware, operating system, sensor range, counter unit, sensor resolution, and the justification for any upper bound on power. Use the same CPU frequency policy, process placement and workload versions across the two variants. If privileged changes would affect a shared system, use its existing authorized settings and record them.

The optional measuring path accepts a readable powercap domain with energy in microjoules and a maximum range. It takes a start and end reading around the timed work. That interval includes acquisition overhead. The elapsed timer and energy acquisition windows are recorded separately. A justified maximum power times the observed window gives an upper bound on possible elapsed energy. When that product is below one counter period, at most one wrap can have occurred. A negative raw subtraction can then be corrected by adding the range. An observation inconsistent with the envelope is rejected.

The mathematical bridge is conditional. If each tick can be charged an energy contribution at most E under a validated platform and workload envelope, then the sum of those contributions is at most E times the tick count. [`energyBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L112) proves this from its per-contribution hypothesis. That hypothesis must cover unmodeled fixed work and sensor boundaries with an explicit accounting rule. It cannot be obtained from the abstract tick count. Idle activity, cache state, meter resolution and counter interference should be checked before publishing a claimed board energy bound.

## Lab 4 · Handle a wrapped meter reading

A synthetic meter has range 100 microjoules. Its starting value is 98 and final value is two. A calibrated power-and-time envelope bounds the energy during the observation by five microjoules. Compute the delta and explain what changes if the envelope is 120 microjoules.

Solution. One wrap gives 100 minus 98 plus two, or four microjoules. The value fits the first envelope. An envelope of 120 allows repeated or unrecognized wraps and cannot establish an unambiguous delta from the two readings. The certified workload says nothing about that ambiguity. The Rust unit tests reproduce the accept and reject cases. [`wrappedDelta`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L125) proves the one-wrap identity, and [`deltaFixture`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/01-foundations/01F-can-a-program-carry-its-energy-budget/lean/Budget.lean#L132) checks the four-microjoule arithmetic. These are synthetic meter inputs, not hardware measurements.

# Replicate and try to falsify

A board replication can test this claim: within a fixed sensor domain and stated operating envelope, a per-tick allowance plus calibrated fixed overhead upper-bounds every observed energy sample from the two workloads. Freeze the allowance, acquisition window, calibration and included workloads before collecting test data. Retain raw paired samples. A valid sample above the bound falsifies the claim for that setting. Samples below the bound do not prove it for all programs. Conversely, detecting energy differences between work patterns with equal abstract counts would demonstrate that the equal count alone fails to predict the measured energy. The supplied project has no physical observation to resolve either claim yet.

The README records the host run, simulator-free certificate checks, Lean build and optional board path. To close this draft, use an authorized physical board with a readable calibrated energy counter for the observed domain, or adapt the acquisition adapter to a calibrated external meter and preserve its raw samples. A credible power envelope and repeated paired measurements are required in either case.

# Primary references

[Rust Instant](https://doc.rust-lang.org/std/time/struct.Instant.html) defines the elapsed-time interface. [Rust black box](https://doc.rust-lang.org/std/hint/fn.black_box.html) documents the optimizer hint used at the measurement boundary. The recorded compiler is [Rust 1.87.0](https://github.com/rust-lang/rust/releases/tag/1.87.0). [Linux 6.12 powercap](https://www.kernel.org/doc/html/v6.12/power/powercap/powercap.html) specifies the sensor interface and domain hierarchy. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proof language.
