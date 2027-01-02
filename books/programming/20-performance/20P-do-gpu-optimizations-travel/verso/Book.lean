import VersoManual

open Verso.Genre Manual

#doc (Manual) "Do GPU Optimizations Travel?" =>
%%%
authors := ["AItoBit"]
%%%

20P · Draft. This lab asks whether the settings selected on one GPU generation remain useful on another under a fixed tuning budget. The code compiles for the two intended architectures. The real collection still needs both devices. The exercises use synthetic data. A separate literature example reports an external result. To follow the lab, you need arrays, integer division and the median of a sample. Begin with the six-label examples if you are deciding whether to pay for a fresh search.

# Turn a speed claim into an experiment

You tune a kernel on an Ampere system and deploy it to a Hopper system. Which configuration do you carry over, and how much could you gain by tuning again? A useful experiment separates two questions. A ranking question asks whether two configurations that were ordered one way on the first device switch order on the second. A deployment question asks how the chosen source configuration performs against the configuration you would have chosen with the same budget on the target. A few rank changes can leave the best choice intact, while a reversal at the top can make transfer expensive.

Use one operation with a clear reference. For each row of a dense matrix, add its columns to produce one scalar. Fix three shapes before observing any performance. The extents are 257 by 1023, 512 by 4096, and 509 by 4097. The last width introduces a one-column tail for every block size in the design. The wide aligned shape provides a useful comparison. These three shapes form the experimental workload, so conclusions describe them and the selected hardware.

The input at row r and column c is the remainder of 17r plus 13c modulo 23, minus 11. Every entry is an integer between -11 and 11. The total absolute magnitude of any row is at most 45,067. Binary32 represents all integers of magnitude at most 16,777,216 exactly, so any intermediate sum of disjoint terms also fits in its exact range. This input lets the collector insist on exact numerical agreement even when the reduction order changes. It says nothing about the error on a data set with widely varying noninteger values.

# Compare concrete schedules

The CUDA kernel launches one block per row. Its tunable block size is 128, 256 or 512 threads. The unroll factor is one or two. Thread lane l loads l and, when unrolling twice, also l plus the block size. The next base advances by the product of block size and unroll factor. Every load checks the column bound. After writing its local sum to shared memory, the block halves the active prefix in each synchronized reduction step. Thread zero stores the output. No other block reads the shared array.

The Triton kernel launches one program per row. It uses vector lengths 128, 256 or 512 and warp counts four or eight. Each iteration adds a masked vector of columns to an accumulator of that width. The kernel then reduces the vector and stores one value. Index guards are necessary even though the selected widths are known to the compiler. Compilation happens separately for each specialized width and schedule. Configuration labels have meanings within a backend. A Triton vector length and a CUDA thread count cannot be interpreted as the same intervention.

The geometric invariant is division with remainder. For positive stride S, every nonnegative column c has a unique representation as S times chunk plus slot, with slot less than S. In CUDA, use stride equal to the number of threads times the unroll factor. Divide slot by the number of threads to obtain the unroll position and take the remainder to obtain the thread lane. In Triton, a single vector length is the stride, with slot equal to the vector lane. Masking discards out-of-range positions. Lean's `reconstruct`, `unique_chunk_slot`, `cuda_lane_unroll` and `cuda_unroll_in_range` verify these index facts. `exactSum_blocks` and `exactSum_permutation` establish the mathematical reduction invariant when the blocks cover the input exactly. The CUDA and Triton sources remain separate programs from the idealized model. The Triton interpreter gives an additional check on the actual kernel source. It ran on the CPU for the three study shapes and four small tail cases at each of three block widths. Every row sum was exact and output guard cells were preserved. Interpreter results cannot establish warp scheduling, device correctness or timing.

## Trace a tail by hand

Use the first five entries of row zero, (-11, 2, -8, 5, -5). To draw a small diagram in your head, shrink a CUDA block to two lanes with two loads per lane. At base zero lane zero visits columns 0 and 2, giving -19. Lane one visits columns 1 and 3, giving 7. At base four only lane zero finds a valid element. Its total becomes -24. The sum of both lanes is -17. If a loop runs only over complete chunks it returns -12, even though its reduction tree is perfect. The function `test_exact_fixture` checks the reference values. The actual study uses much larger blocks.

For R rows of width C, the mathematical reduction reads RC inputs and writes R outputs. Each binary32 value occupies four bytes, so useful input and output account for 4R(C + 1) bytes. This counts payload. Transactions, cache effects and spills require separate instrumentation. A fixed-size implementation does work proportional to RC for positive extents. To expose the cost hidden by that statement, take B CUDA threads and U loads per thread. Each row makes ceiling(C / (BU)) visits to chunks, checks at most B times U positions per visit and combines B partial sums in log base two of B reduction stages. This last count assumes a power-of-two block and a barrier between successive stages. Doubling a block can remove a chunk and still add work to the tree.

A useful control would keep the row count fixed and vary only the width from 4096 to 4097. Our two wide shapes change both dimensions. Their difference alone cannot isolate the cost of the tail. A follow-up should run both widths at 509 rows, hold the chosen schedule fixed, randomize order and compare time per row. A discrepancy that disappears at fixed row count would weaken the explanation based on the extra masked chunk.

# Keep the searches equally expensive

Choose one GPU in each generation. Record model, compute capability, UUID, driver, toolkit, clock policy and power settings. Use the same source, toolchain and workload on both. Two software configurations on one GPU cannot answer the architecture question. An Ampere A100 and Hopper H100 are appropriate planned targets for the included native builds. Report the actual devices used, because memory capacity, clock and system differences may still confound a claim about architecture.

For each backend and shape, check each candidate result, warm it up, and shuffle configuration order within each round. Keep initialization and transfers outside the device-event interval. Batch 20 launches between two events, synchronize the end, and divide elapsed milliseconds by 20. Archive every batch mean with its phase, sample index and provenance. Batching stabilizes event resolution and still permits host submission gaps to influence spacing. Treat reported values as event-bracketed averages for this launch protocol.

Run five tuning rounds followed by nine confirmation rounds. Select each device's winner only from its five tuning samples. The confirmation phase evaluates the two winners and the remaining candidates without using those samples to update the selectors. For equal tuning medians, choose the first configuration label in byte order. A lower confirmation median for the transferred configuration can occur when the originally selected local configuration moves in the later measurement. Preserve the direction of the comparison. Clipping such a result to zero discards information.

## Exercise 1 · Audit the budget and detect lost batches

Compute the number of tuning and confirmation observations on one device for one backend. Delete a sample from the synthetic trace and ask the R validator to process it.

Solution. There are three shapes and six choices within each backend. Five rounds give 90 tuning observations. Nine rounds give 162 confirmation observations. Each tuple of shape, configuration, phase and repetition must appear exactly once. A total count of 252 alone cannot spot a missing key replaced by a duplicate. R compares the full expected grid and rejects missing or duplicate keys before it computes any median. `exercise1_budget` checks the arithmetic in Lean. The first section of `test_analysis.R` exercises the omissions and wrong-provenance path.

# Count changes in ranking

For each shape and backend, compute each configuration's median confirmation time on each device. Consider every unordered pair of configurations. A pair is comparable when neither device reports a near tie. Here two medians are a near tie if the larger is no more than 102 percent of the smaller. This two percent threshold is an experimental convention fixed before measurement, not a statistical confidence claim. Count a reversal if one device favors the first configuration and the other favors the second. Report reversed pairs, comparable pairs and all possible pairs.

The denominator matters. With six choices there are fifteen pairs. If fourteen pairs are near ties, a rate of one out of one conveys far less than fifteen out of fifteen. If no pair is comparable, report an undefined rate. Pairs share configurations and are therefore dependent. Avoid treating fifteen pairs as fifteen independent trials. Report by shape and backend, and use independent replications of the full experiment before estimating cross-run variability.

## Exercise 2 · Remove a near tie from the denominator

For three choices x, y and z, take medians (100, 101, 200) on device A and (200, 150, 100) on device B. Compute the comparable and reversed counts.

Solution. The x/y pair is within two percent on A and is removed. On A both x and y are faster than z. On B both are slower than z. Two pairs are comparable, and both reverse. In Lean, `exercise2_near_tie` computes this outcome, `reversal_count_le` bounds reversals by comparable pairs and `symmetric_pair` proves that interchanging the devices preserves a pair's reversal status. R also checks a case with no comparable pairs and reports a missing rate.

# Measure the cost of transferring a winner

For a fixed shape and backend, call the tuning winners on the two devices A-best and B-best. The transfer ratio from A to B has the target confirmation median of A-best in the numerator and the target confirmation median of B-best in the denominator. Values greater than one favor retuning. Report the medians as well as their ratio so that readers can see the absolute scale. Compute the reverse direction separately. The reversal count is symmetric under exchanging devices, but transfer compares two possibly different target denominators.

## Exercise 3 · Work a complete reversal using a fixture

The fixture generator assigns artificial increasing times to the six configurations on source A and decreasing times on target B. It adds increments of 0.001 across repetitions. Check all pairs, then compute B's ratio for importing A's winner.

Solution. Every pair is separated by more than two percent on each device and changes order, giving 15 comparable pairs and 15 reversals. The B confirmation medians for the imported and local choices are 6.004 and 1.004 in the fixture. Their ratio is about 5.9801. Lean's `exercise3_fixture` computes the exact pair counts on the same medians scaled to integer micro-units. R retains the synthetic label and its regular analysis entry point rejects those data. This result illustrates the calculation and describes no GPU.

## Exercise 4 · Explain a transfer ratio below one

Keep the selections from Exercise 3. Set only the target confirmation time of the imported choice to 0.800 in the synthetic trace. Should the target's tuning winner change? What does the new ratio mean?

Solution. The target tuning winner is fixed by the tuning data and does not move. Its confirmation median is still 1.004. The transferred candidate is faster in this constructed confirmation phase, so its ratio is below one. Lean's `gap_negative_iff` relates the signed gap to the ordering of the two times. `exercise4_negative_holdout` computes the gap as -204 in the fixture's integer units. The R test alters only confirmation observations and checks that the tuning winner stays the same. In a real run this outcome may warrant repeat experiments, but must be included as observed.

# Decide whether a new search pays for itself

You are shipping a fixed workload on a new device. Your colleague reports that ten of fifteen configuration pairs changed order. Before booking time for another search, ask which ten. The schedule you intend to use might beat the other five on both devices.

## Exercise 5 · Reverse the field behind the winner

Six configurations a through f take (10, 20, 30, 40, 50, 60) ticks on the source. On the target, the same labels take (10, 60, 50, 40, 30, 20). In this constructed case each tuning median equals its confirmation median. Count reversals, compute the transfer ratio and decide whether an extra search costing 100 ticks can recover its cost.

Hint. Divide the pairs into those containing a and those that exclude it.

Solution. The five pairs containing a keep their order. The other five configurations form ten pairs, and every one reverses. Even the closest times are outside the two percent band. Both searches choose a. The transfer ratio is 10 divided by 10, exactly one. Repeating the operation a million times still saves zero ticks. The result appears in the first row of the R example and in the Lean theorem `exercise5_stable`.

## Exercise 6 · Change just the leaders

Keep the source and the 100-tick search cost. Replace the target vector by (20, 10, 30, 40, 50, 60). How many pairs reverse? Find the first positive number of launches at which a fresh search makes the strictly cheaper deployment. Check the preceding launch too.

Hint. A one-time cost and a cost per launch have different units. First write two totals for the same number of launches.

Solution. Only a and b swap order. The source sends a, which takes twice as long as b on the target. For n launches, importing costs 20n ticks. Retuning costs 100 plus 10n ticks. After ten launches both cost 200. At eleven the totals are 220 and 210. This time one reversal matters more to the deployment than the ten in Exercise 5. The theorem `exercise6_swap` checks the pair count and the first winning launch.

```
Rscript code/decision.R
Rscript code/test_decision.R
```

The test compares the formula with a separate enumeration of total costs. It covers every integer search cost from zero through 40 and both launch times from one through 12, for 5,904 triples. A strict improvement saves at least one tick per launch in this domain. Looking through launch number cost plus one therefore suffices. The two examples and the entire test grid are artificial.

## Prove the threshold

Let C be a nonnegative, one-time extra search cost in ticks. Let I and L be the positive integer ticks per launch for the imported and locally selected choices. Both paths perform the same work. Assume serial execution, constant times and no overlap between search and production. Any setup cost shared by the two paths cancels. Charge any extra compilation, validation and warmup on the local path to C.

If I is at most L then multiplying that inequality by n and adding a nonnegative cost to the local path rules out a strict saving. Otherwise put d equal to I minus L. For n launches the condition C + nL < nI is exactly C < nd. Divide C by d with remainder, obtaining C = qd + r with a nonnegative remainder r strictly below d. For n at most q we have nd at most C. For n at least q + 1 we have nd at least qd + d, which exceeds C. Thus the first winning launch is one plus the integer quotient. This proof includes the case of zero remainder, where rounding up the quotient alone would incorrectly count equality as a win.

The Lean declaration `firstWin_spec` proves both directions for every natural-number horizon and cost. The R function `first_win` uses integer-valued inputs through 2 to the power 25. It checks the two neighboring totals using products with the saving. Even the larger product is at most the cost plus one saving, hence at most 2 to the power 26, exactly representable in binary64. The implementation rejects fractional input. Choose a common tick unit before using the model. A nearly tied result may change with rounding.

## Test the assumption that drives the decision

Consider a hypothetical service with a search cost of 100 ticks, a planning horizon of 12 launches and the two times from Exercise 6. The estimated saving is 120 ticks before the search charge. Suppose the imported setting could instead take 19 ticks and the local one 11. Now the saving is only 96 ticks. The decision changes even though the ordering survives. Such an interval is a sensitivity scenario. Estimating how often either scenario occurs requires independent runs.

In a deployment trial, record elapsed wall time from the decision to the last result for both strategies. Randomize strategy order across independent process starts and keep the number of requests fixed. Compare the observed sign of the paired total-time difference with the prediction at the same horizon. If a warm compiler cache makes the search cheaper, the crossing should move earlier in warm trials. If contention instead increases the local launch time, the per-launch saving should shrink even after warmup. Log setup and execution separately to distinguish these mechanisms. Our device-event traces omit setup and cannot determine C.

# Compare a result from the literature

A different denominator can make two correct reports appear to disagree. In [Towards a Benchmarking Suite for Kernel Tuners](https://arxiv.org/pdf/2303.08976), Jacob O. Tørring and colleagues report the performance of a transferred configuration relative to a target optimum. Section VI.E and Figure 5a give a convolution example from RTX 3060 to RTX 2080 Ti at 73.3 percent of optimal performance. The source is the row and the target is the column. This is a published benchmark result, separate from the artificial row sums above.

For fixed work W, throughput is W divided by elapsed time. The ratio of imported throughput to optimal throughput cancels W and leaves optimal time divided by imported time. Inverting 0.733 gives about 1.364, so this published percentage corresponds to about 36.4 percent extra time under that interpretation. The percentage was rounded in the paper. We reconstructed the conversion only. Our six-choice experiment uses a budget-limited local winner evaluated on fresh samples. A local winner can lose on confirmation, even when the optimum over those confirmation samples could not.

A useful replication would first reproduce the benchmark's configuration set and direction of transfer, then change only the selection budget. A difference after substituting our row sums would combine changes of workload, hardware and selection strategy. Such a comparison could motivate another experiment but would not identify which change caused the difference.

# Reproduce the available checks

The repository contains a compiled-edition draft, native CUDA and Triton collectors, the base-R analyzer, deterministic fixtures, CPU indexing checks and Lean proofs. On x86-64 the CUDA host program and both device architectures compiled with NVCC 12.8.93. Triton 3.3.1 emitted 36 cubins across the two targets, shapes and configurations. CPU geometry checks covered both indexing families including their tails. R 4.5.0 ran the six worked exercises. These are offline compilation, CPU simulation and synthetic analysis results, respectively.

```
(cd lean && lake build)
python -B -m unittest discover -s code -p check_geometry.py -v
Rscript code/test_analysis.R
Rscript code/test_study.R
Rscript data/make_fixture.R build/synthetic
Rscript code/analyze.R --fixture build/synthetic/source.csv build/synthetic/target.csv
```

The CUDA probe could not initialize a usable driver in this environment. No real samples were recorded. The GPU collectors must still run on two devices and pass their reference checks. The next step is to run both collectors under the fixed budget on each device and archive the raw traces, including software and device identities. The capture helper binds both collectors to one requested physical GPU, writes metadata before and after, validates the two traces and verifies their provenance fields before promoting the directory. It records SHA-256 checksums for transfer integrity. Its CPU tests use stand-in commands, including deliberate collection and validation failures. The study analyzer verifies all four traces together. It rejects mismatched device names, architectures, UUIDs, drivers and run IDs between backends. The Lean statements `pairedDevices_spec` and `wrong_device_pair_rejected` express the metadata contract over abstract records. R tests cover mismatched traces with synthetic inputs. Then use the R results to complete the study, giving the workload-specific reversal counts and both directional transfer costs.

# References and evidence

Sources checked on 30 December 2026 include the 2023 [BAT 2.0 study by Jacob O. Tørring et al.](https://arxiv.org/abs/2303.08976), Section VI.E, and the timing guidance below. The [CUDA C++ Best Practices Guide](https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/index.html#timing) explains event timing and how asynchronous launches affect host timing. The [Triton interpreter guide](https://triton-lang.org/main/programming-guide/chapter-3/debugging.html#using-the-interpreter) explains the CPU debug mode. The [Triton fused softmax tutorial](https://triton-lang.org/main/getting-started/tutorials/02-fused-softmax.html) illustrates row-oriented reduction and masked tile bounds. The [R median documentation](https://stat.ethz.ch/R-manual/R-patched/library/stats/html/median.html) states the sample statistic used in the analysis. The neighboring volume 19D explains why an exact integer argument does not justify arbitrary floating-point reassociation.

The draft's evidence directory records the exact commands, receipt versions, simulated cases and compilation outcomes. Lean checks the integer schedule and metric statements under the hypotheses listed in the proof map. It does not certify the GPU runtime or empirically measure device performance.
