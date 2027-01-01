import VersoManual
open Verso.Genre Manual

#doc (Manual) "The Runtime Cost of Abstraction" =>
%%%
authors := ["AItoBit"]
%%%

# One operation, several machine programs

Suppose a telemetry service must sum a derived quantity for every reading
below a threshold. Three team members write the same computation. One uses
a loop, one writes an iterator pipeline, and the third supplies a callback.
A reviewer says the loop wins because abstraction has a cost. The question
has a more precise answer. Which machine instructions does each compiler
emit, which work was moved out of the timed interval, and which observations
change when the code starts allocating?

You need a working knowledge of arrays, basic compilation, and medians.
The book uses a fixed exact arithmetic task to keep numerical errors
from being mistaken for performance improvements. The laboratory implements
the same task in Rust, C++ and Swift.

# The common contract

Each input is an array of unsigned integers between 0 and 4095, inclusive.
An element passes if it is strictly below a threshold between 0 and 4096.
The result is the sum of `3*x+1` for passing elements. The random-looking
input follows a deterministic linear congruential recurrence over 32 bits.
The benchmark uses bits 12 through 23 as the sample so that the generator
has the same integer behavior in each language. The second seed in the
edge tests checks reuse of the contract on a distinct input.

The inputs limit the maximum length to two million elements.
A selected element contributes at most 12,286, so the sum is at most
24,572,000,000. This bound is below the 64-bit unsigned limit. Swift uses
wrapping arithmetic in the hot loop, while C++ unsigned arithmetic wraps
by its language rules. Under the size and value bounds, both are equivalent
to the mathematical sum. The executable oracle uses Python integers and
reexpresses bit extraction as division and remainder.

The empty array, threshold zero and threshold 4096 cover the cases in which
no element or every element passes. The programs reject a threshold of
4097 with an exit status of 2 and without a result. Timing is considered
only after exact agreement with the oracle.

# Five ways to implement the loop

The direct version combines eligibility, transformation and reduction in one
loop. A lazy pipeline describes the same process as separate stages using
Rust's iterator adapters, C++ ranges views, or Swift's lazy sequence.
The source expresses composition. The compiler still has to eliminate
adapter machinery or vectorize the resulting loop, if it can.

A callback receives the transform at runtime. The callee is exposed as a
function pointer in Rust and C++ or as a closure in Swift. Each source
makes the choice opaque to the hot loop, but an optimizer is free to
specialize code if it can find the target. Inspect the generated program
before claiming that an indirect call survived.

The fresh and reuse variants both write passing values into separate
storage and make a second pass to reduce them. Fresh asks for capacity
each time. Reuse acquires it before the timer and retains it across samples.
Both are included because comparing direct with fresh would mix the costs
of materialization and storage lifetime. The fresh versus reuse difference
can include allocation, deallocation, reuse of mapped pages, initial
writes, and cache effects. It does not measure allocator instructions in
isolation. The harness measures a small dispatch overhead as part of each
invocation.

All five perform linear work in the input length and the retained count.
Direct, pipeline and callback have constant additional logical storage.
The materializing programs reserve capacity proportional to the entire
input length even though only selected entries are written. Thus threshold
can change memory traffic without changing the reservation request.

# A proof of equality and its boundary

Let `gather` map a transform over the selected list and `reduce` add that list.
Let `streamed` traverse the source once with an accumulator. The Lean
theorem [`RuntimeAbstraction.accumulatorInvariant`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L19) states that the streamed
result equals the initial accumulator plus the reduction of the staged list.
The empty case immediately returns the initial accumulator. If an element
fails the test, both sides discard it. If it passes, the recursive step
adds its transformed value to the accumulator. Associativity of natural
number addition makes that step equal to adding the transformed head to
the staged reduction. Instantiating the start value at zero gives
[`RuntimeAbstraction.streamingMatchesMaterialization`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L28).

In [`RuntimeAbstraction.callbackMatches`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L32), the explicit hypothesis is that
the supplied callback agrees with the fixed transform for every input.
The proof rewrites using pointwise equality. An effectful callback that
also changes state falls outside this model. A function that modifies
the transform or calls it a different number of times can no longer use
the theorem to establish agreement.

[`RuntimeAbstraction.retainedLengthBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L37) proves at most one output per
input. [`RuntimeAbstraction.sumBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L48) proves the maximum sum under the
element bound and [`RuntimeAbstraction.boundedInputsFit`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L64) adds the benchmark's
array length restriction. These theorems explain the numeric contract.
They model neither allocators nor instructions chosen by a compiler.

# A benchmark that keeps its pairs

The harness warms every process twice, then records one timed invocation.
Each block covers all five methods once and rotates their positions.
The next cycle reverses the rotated orders. There are ten blocks per
combination of input length and threshold for each compiler. Keep the
observed raw checksums and times. Repeated samples are recorded as monotonic
wall-clock times rather than normalized estimates.

The main comparison uses two input lengths, 4,096 and 1,048,576, and
two thresholds, 256 and 3,072. Comparing fresh and reuse across the same
blocks gives paired ratios. The first and third quartiles summarize
within-run dispersion. Those quartiles are descriptive rather than confidence
intervals. A single runner can share hardware with other workloads.
Scheduling jitter, frequency changes, page state and runtime allocator
versions can affect the rankings. Compiler lineups are compared on a
single reported hardware configuration whenever all versions ran in the
same job.

The benchmark archives compact assembly excerpts for Rust and C++ and
optimized SIL for Swift. The readout keeps instruction windows and call
sites. SIL is intermediate code, so it is evidence about specialization
and retained applies at that stage. It alone cannot establish what exact
instructions ran on the CPU. The diagnostics record flags, target versions,
CPU model visible to the worker and process affinity.

# Laboratory and solutions

## Exercise 1 · Work out the answer by hand

Use input `0, 1, 2, 3, 4095` with threshold 3. Which values reach the
buffer and what integer is returned? Repeat with a threshold of zero and
explain the result for empty input.

**Solution.** The retained inputs are 0, 1 and 2. The strict comparison
excludes 3. The transformed buffer contains 1, 4 and 7, so the sum is 12.
A threshold of zero excludes all nonnegative values. Empty input also
sums to zero, whatever the threshold. The exact statements are
[`RuntimeAbstraction.exerciseHandCalculation`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L76) and
[`RuntimeAbstraction.exerciseEmptyAndRejects`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L85). The three executable sources
show the five implementations, and `run.py` checks each one against an
integer oracle on concrete edge cases. The generated inputs supplement
the hand-calculated list instead of using it as a performance sample. To
replicate the native five-element test by hand, expand five recurrence steps
from seed 42. The values are 2459, 2293, 3211, 3989 and 692. At threshold
4096 every reading passes and the checksum is 37,937. This second arithmetic
fixture is included in the same Lean declaration.

## Exercise 2 · Compute the actual upper bound

Why does a 32-bit accumulator not satisfy this contract? Find an input and
threshold that can overflow it. Then give the bound for a 64-bit accumulator.

**Solution.** A list of two million copies of 4095 all pass at threshold
`4096`. Each contributes 12,286 and the resulting sum, 24,572,000,000,
exceeds 4,294,967,295. The Lean bound applies to every input in the
benchmark domain and does not need the pseudo-random generator to hit
this extreme. The exact overflow witness is recorded in
[`RuntimeAbstraction.exercise32BitBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L81). Run `bash code/check-bound.sh`
for three standalone implementations of the boundary calculation. This
computes the checksum symbolically from the constant input instead of
allocating a two-million-element array. It checks numeric width separately
from the measurements.

## Exercise 3 · Compare allocation policies with matched blocks

How many capacity requests does each policy make over ten invocations in
the simple reservation model? Inspect the observed timings at threshold
3,072 and compare fresh, reuse and callback in the same blocks. Do not
interpret a pooled median across different compiler versions as a paired
comparison.

**Solution.** In the model, fresh requests capacity ten times and reuse
once before all invocations. The general positive-sample statement is
[`RuntimeAbstraction.exerciseReservationModel`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/lean/Reduction.lean#L93). This is about requested
reservation events, not calls to an operating-system allocator. Run the
commands below with the appropriate toolchain labels. The comparison script
computes per-toolchain ratios and counts strict within-block rank changes.
If fresh is slower than callback and reuse is faster, the chosen lifetime
of storage changes the ranking against callback on that block. Other
outcomes are informative and must also be preserved.

```
python3 code/run.py rust 'rustup run 1.87.0 rustc' observed 1.87.0
python3 code/run.py cpp g++ observed 14
python3 code/run.py swift swiftc observed 6.1.2
python3 code/summarize.py observed
cd lean && lake build
```

# Measured results

The [hosted run](https://github.com/AItoBit/programming-ai-cryptography-books/actions/runs/53163629790)
completed on one x86-64 Ubuntu 24.04 worker with an AMD EPYC 9V74, Linux 7.0.0-1020-azure and one logical core in the process affinity.
It produced 1,200 checked timings, 120 edge assertions and six rejected
out-of-range invocations. These are the reported versions of binaries
that actually ran. The artifact includes the Swift SDK archive hashes.
The compact table gives median duration in microseconds for 1,048,576
readings at threshold 3,072. The final column is the median of the ten
within-block fresh/reuse ratios, so it need not equal the ratio of the
displayed medians.

```
Compiler         direct  pipeline  callback     fresh     reuse   paired F/R
GCC 13.3.0       2037.48   2273.25   2778.43   2371.19   2309.83        1.02
GCC 14.2.0       2005.03   2406.67    2722.0   2168.67   2149.83        1.01
Rust 1.87.0       705.61    865.54   2981.54   2350.37   2383.18        0.99
Rust 1.101.0      442.61    866.02   2872.24   2370.36   2402.36        0.98
Swift 6.1.2       464.03   2188.01   3029.84   4234.39   4259.49        0.99
Swift 6.2.2       449.39   2127.22    3202.3   4522.66   4529.18         1.0
```

The full summary records within-block reversals against the callback.
Across the 40 blocks per compiler, fresh was slower than callback and
reuse was faster on 9 blocks in total.
The reverse strict order occurred on 2
blocks. The same collection includes blocks with neither order. Inspect
the paired quartiles for each size and threshold before generalizing a
rank reversal. Moving the allocation boundary can change a rank in a
small experiment even when the two methods perform the same logical work.
This replication does not establish an inherent gain from reserving
capacity earlier. An [independent hosted run](https://github.com/AItoBit/programming-ai-cryptography-books/actions/runs/53163214477)
on an Intel Xeon Platinum 8573C retained the same checksums across all
1,200 observations. For example, with GCC 13.3.0 at 1,048,576 readings
and threshold 3,072, the Intel data put the pipeline ahead of the direct
loop, while the AMD worker put it behind. These are differences across
workers and runs, so they do not identify a hardware-only causal effect.
The Intel data are retained separately in `data/replication-intel`.

The C++ callback excerpts show a register-indirect call in both GCC
versions. Both Rust excerpts retain a register-indirect callback as well.
The Swift callback excerpts show an apply to the closure argument in
optimized SIL. The Rust materializing variant calls a distinct
`sum_buffer` routine whose generated code uses packed integer addition.
These observations explain some avenues for testing performance
differences. They do not identify the precise time spent in allocation
or dispatch. All raw timings and code excerpts are available in the
[measurement directory](https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/programming/06-functions-and-abstraction/06P-the-runtime-cost-of-abstraction/data).

# A follow-up that can fail

For a fixed compiler, test whether the extra cost of fresh capacity depends
on selected fraction after keeping output bytes and allocation request
size visible. Add several thresholds, record actual allocator calls in a
separate diagnostic pass, and randomize blocks across independently started
processes. The claim that one extra capacity request explains the timing
gap is falsified if the request is optimized out or if the gap disappears
under a different allocator despite the same request count. A separate
counter based on memory events would distinguish code-generation changes
from changes in the lifetime of pages.

# References

[Rust Iterator API](https://doc.rust-lang.org/1.87.0/std/iter/trait.Iterator.html)
and the [1.101.0 API](https://doc.rust-lang.org/1.101.0/std/iter/trait.Iterator.html)
document the adapters used by the Rust implementation.

[Working draft N4861](https://timsong-cpp.github.io/cppwp/n4861/ranges)
documents range adaptors as used by the C++20 implementation.
[GCC 14.2 optimization options](https://gcc.gnu.org/onlinedocs/gcc-14.2.0/gcc/Optimize-Options.html)
describe the optimizations enabled by the selected level.

[Swift LazySequenceProtocol](https://developer.apple.com/documentation/swift/lazysequenceprotocol)
documents the lazy methods, and the
[Swift intermediate language reference](https://github.com/swiftlang/swift/blob/main/docs/SIL/SIL.md)
defines SIL constructs mentioned in the evidence.

[GitHub Ubuntu 24.04 runner image](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2404-Readme.md)
describes the hosted environment. Exact compiler releases and runner images
used for these experiments are recorded with the samples.

T. Mytkowicz, A. Diwan, M. Hauswirth and P. F. Sweeney,
[Producing Wrong Data Without Doing Anything Obviously Wrong](https://research.ibm.com/publications/producing-wrong-data-without-doing-anything-obviously-wrong), ASPLOS 2009. The paper measures how environmental details can change timing conclusions.
