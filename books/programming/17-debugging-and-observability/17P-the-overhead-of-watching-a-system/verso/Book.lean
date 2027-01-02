import VersoManual
open Verso.Genre Manual

#doc (Manual) "The Overhead of Watching a System" =>
%%%
authors := ["AItoBit"]
%%%

# Put observation inside the experiment

A team adds tracing to a service and notices that request latency has changed. Before attributing the change to tracing, compare the same workload under different observation rates and account for what each rate misses. This book builds a small three-language experiment with a common traffic generator. You need loops, integer arithmetic, basic command-line tools and an understanding of latency percentiles. Rust, Java and Go execute an identical synthetic operation. Each can emit one span per sampled request to a buffered local file.

The goal is to separate evidence about missing spans, process CPU use and per-request latency. These measurements have different boundaries. An operation may become slower while the overall process uses little additional CPU, especially when startup dominates a short run. A fast median can coexist with worse high-percentile latency. The experiment records the underlying observations so these distinctions can be inspected directly.

# Freeze the work before comparing rates

A request carries one integer from zero through one million and two. Repeat a small arithmetic update 96 times. Multiply the current value by 17, add 23, and take the remainder modulo one million and three. The result remains in range after every update. For an input of three, the first update returns 74. Multiplication and addition stay below the signed 64-bit limit by a large margin. The operation is synthetic and dominated by arithmetic rather than by external service time.

The Python driver writes a single seeded payload stream, uses the same first three thousand inputs for warm-up, and next sends twelve thousand measured requests in the same order to all three implementations. Accumulate and print the warm-up and measured sums so the work has an observable consequence. Python verifies those sums by the closed form of a repeated affine map. The final value is the original payload times 17 raised to the power 96, plus 23 times the sum of the first 96 powers of 17, reduced modulo the same integer. Induction derives the formula because one more application multiplies the previous coefficient and offset by 17 and adds 23. Matching batch sums checks an observable aggregate rather than establishing equality for every individual request.

The rate-zero case disables trace emission. The other cases keep one request per period of one, four or sixteen, starting with request zero. This is deterministic periodic sampling. It makes missing IDs exactly predictable and allows paired timing trials to use identical sampling choices. Periodic sampling can align with regular traffic patterns. The generator here varies payload values reproducibly but does not simulate a real periodic arrival process.

# Count observed and missing spans

A span is a row with a request ID and two clock readings relative to the origin of that process run. A selected request emits exactly one such row. After completion, the driver checks the complete sequence of sampled IDs and ensures each end coordinate is at least its start coordinate. This distinguishes rows intentionally omitted by sampling from a selected row missing because recording failed. The latter would make the experiment fail its integrity check.

For positive request count n and period p, the selected IDs are zero, p, twice p and so on while the ID is less than n. The greatest selected multiple has coefficient equal to the integer quotient of n minus one by p. Add one to count the zero multiple. Twelve thousand requests with period four yield three thousand spans and nine thousand intentionally missing spans. Period sixteen yields 750 spans and 11250 omissions. The rule also works for a partial last group. Seventeen requests sampled with period four include IDs zero, four, eight, twelve and sixteen.

The Lean model in `lean/Sampling.lean` defines selection and the counting formula. `disabled` verifies the off configuration and `nested_period` shows that selecting every sixteenth request selects a subset of every fourth request. `recorded_bounded` uses the bound on division of a natural number to show that the formula cannot exceed the request count. The exact exercise witnesses check the run sizes and a partial window. The trace integrity checks establish which spans the native programs actually wrote.

# Use two clock boundaries

Start a request timer before performing the arithmetic. If it is selected, capture an end timestamp for the span and append a formatted row to a buffered file. Then capture the final latency timestamp for that request. The request interval therefore includes trace formatting and a write into the local buffer when sampling selects that input. It excludes loading the workload, the initial warm-up and the final flush. When a buffer fills during the loop, the corresponding write can be visible to the request timer.

Measure the child process from launch to exit separately. Record user plus system CPU time using Linux resource accounting before and after the child. Divide by the observed process wall time and multiply by one hundred for process CPU use as a fraction of one core. This measure includes startup, reading and parsing, warm-up, the measured loop, final flushes and runtime shutdown. It can exceed one hundred if a runtime uses multiple threads. It does not have the same boundary as a request duration or imply a per-request CPU cost.

All timers are local monotonic clocks. The Rust, Java and Go implementations have separate process origins and their elapsed values do not require aligned wall clocks. The Java virtual machine can still optimize code after warm-up. OS scheduling, allocation and processor clock changes can affect all three programs. Record compiler versions, host information, raw latencies and the order of trials. No absolute latency claim should depend on a single replication.

# Compare paired replications before drawing conclusions

For each implementation, run three replicate blocks. Within a block, run all four sampling rates in a seeded permutation. Each has the same measured payload sequence. For a sampled rate, subtract the unsampled p95 within that block. Report the minimum, median and maximum of these paired differences. The process CPU seconds are paired the same way. The comparison avoids mixing changes in workload with changes in trace configuration, while allowing startup and OS noise to remain visible.

The empirical 95th percentile uses the nearest-rank rule. Sort the n latency observations and select the ceiling of 95 times n divided by one hundred, using one-based indexing. Twenty observations select the nineteenth sorted value. The Lean declaration `rank_exercise` checks that arithmetic. It establishes an index, not a guarantee about future latency. The number of independent process replications is three, even though each run reports thousands of request measurements. A narrow range over those replications is not an interval for other hardware or production deployments.

The arithmetic kernel uses a fixed number of operations per request. Sampling emits space proportional to the number of selected rows. The latency harness retains one number per request and sorts it to calculate percentiles, which costs n logarithmic comparisons in the worst case for its general-purpose sort. All latency exports happen after the measured request loop. The experiment includes their cost in the process envelope and accounts for them separately from the trace selection rule.

# Exercises

**Count the omissions.** Predict the span counts for all four rates, and find the IDs for a partial run of seventeen requests sampled every fourth request. Compare with the collected ID sequences.

**Check the arithmetic control.** Compute the first update from payload three and explain why the compiler cannot simply erase the measured loop. Does a common checksum prove that each request returned the same result?

**Read a paired latency.** Find the nearest-rank p95 index for twenty values. For a selected rate, reconstruct the paired difference from one block's raw latencies and compare it with the published row.

# Worked solutions

**Count the omissions.** The four counts are zero, 12000, 3000 and 750. Subtract each from 12000 to get omissions. The partial run records five spans, ending at ID sixteen. `counts_exercise` and `partial_window` check these examples. The Python verifier inspects every actual ID from each Rust, Java and Go file.

**Check the arithmetic control.** Seventeen times three plus 23 is 74, below the modulus. Lean statement `arithmetic_exercise` verifies the example and `arithmetic_step_range` proves the general one-step output bound. The checksums printed by the native programs preserve an observable workload result. Distinct mistakes can cancel in a sum, so compare per-request outputs if a stronger correspondence check is required.

**Read a paired latency.** The index is nineteen and the zero-based offset is eighteen. Sort both raw latency streams from the same replicate and language, take their nearest-rank values, and subtract the rate-zero value from the sampled value. The collector computes exactly that difference and stores it with the raw process CPU and wall durations. `rank_exercise` supplies the corresponding small index computation, while the actual latency comparisons remain empirical.

# Propose a stronger measurement

Would an asynchronous exporter preserve most sampled spans with smaller changes in p95 at the same target rate? Keep the recorded ID rule and traffic unchanged, vary buffer size, and introduce a controlled slow collector. Record deliberate omissions separately from overflow losses. If the asynchronous variant reduces p95 by dropping spans that the synchronous path retains, the original accuracy constraint has failed. Verify the common outputs first and run enough independent processes on the target machine to estimate variability.

Run `bash code/check.sh`. Read the raw compressed spans and latency files together with the per-run CSV. The [Linux resource accounting manual](https://man7.org/linux/man-pages/man2/getrusage.2.html) explains the CPU accounting boundary. Language documentation describes the clock APIs. The study measures a local file recorder with periodic sampling and leaves external collection and network overhead for a separate experiment.
