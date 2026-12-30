import VersoManual

open Verso.Genre Manual

#doc (Manual) "Do GPU Optimizations Travel?" =>
%%%
authors := ["AItoBit"]
%%%

20P · Draft. This lab asks whether the settings selected on one GPU generation remain useful on another under a fixed tuning budget. The code compiles for the two intended architectures. The real collection still needs both devices. Every number used to demonstrate the analysis is explicitly synthetic.

# Turn a speed claim into an experiment

You tune a kernel on an Ampere system and deploy it to a Hopper system. Which configuration do you carry over, and how much could you gain by tuning again? A useful experiment separates two questions. A ranking question asks whether two configurations that were ordered one way on the first device switch order on the second. A deployment question asks how the chosen source configuration performs against the configuration you would have chosen with the same budget on the target. A few rank changes can leave the best choice intact, while a reversal at the top can make transfer expensive.

Use one operation with a clear reference. For each row of a dense matrix, add its columns to produce one scalar. Fix three shapes before observing any performance. The extents are 257 by 1023, 512 by 4096, and 509 by 4097. The last width introduces a one-column tail for every block size in the design. The wide aligned shape provides a useful comparison. These three shapes form the experimental workload, so conclusions describe them and the selected hardware.

The input at row r and column c is the remainder of 17r plus 13c modulo 23, minus 11. Every entry is an integer between -11 and 11. The total absolute magnitude of any row is at most 45,067. Binary32 represents all integers of magnitude at most 16,777,216 exactly, so any intermediate sum of disjoint terms also fits in its exact range. This input lets the collector insist on exact numerical agreement even when the reduction order changes. It says nothing about the error on a data set with widely varying noninteger values.

# Compare concrete schedules

The CUDA kernel launches one block per row. Its tunable block size is 128, 256 or 512 threads. The unroll factor is one or two. Thread lane l loads l and, when unrolling twice, also l plus the block size. The next base advances by the product of block size and unroll factor. Every load checks the column bound. After writing its local sum to shared memory, the block halves the active prefix in each synchronized reduction step. Thread zero stores the output. No other block reads the shared array.

The Triton kernel launches one program per row. It uses vector lengths 128, 256 or 512 and warp counts four or eight. Each iteration adds a masked vector of columns to an accumulator of that width. The kernel then reduces the vector and stores one value. Index guards are necessary even though the selected widths are known to the compiler. Compilation happens separately for each specialized width and schedule. Configuration labels have meanings within a backend. A Triton vector length and a CUDA thread count cannot be interpreted as the same intervention.

The geometric invariant is division with remainder. For positive stride S, every nonnegative column c has a unique representation as S times chunk plus slot, with slot less than S. In CUDA, use stride equal to the number of threads times the unroll factor. Divide slot by the number of threads to obtain the unroll position and take the remainder to obtain the thread lane. In Triton, a single vector length is the stride, with slot equal to the vector lane. Masking discards out-of-range positions. Lean's `reconstruct`, `unique_chunk_slot`, `cuda_lane_unroll` and `cuda_unroll_in_range` verify these index facts. `exactSum_blocks` and `exactSum_permutation` establish the mathematical reduction invariant when the blocks cover the input exactly. The CUDA and Triton sources remain separate programs from the idealized model. The Triton interpreter gives an additional check on the actual kernel source. It ran on the CPU for the three study shapes and four small tail cases at each of three block widths. Every row sum was exact and output guard cells were preserved. Interpreter results cannot establish warp scheduling, device correctness or timing.

# Keep the searches equally expensive

Choose one GPU in each generation. Record model, compute capability, UUID, driver, toolkit, clock policy and power settings. Use the same source, toolchain and workload on both. Two software configurations on one GPU cannot answer the architecture question. An Ampere A100 and Hopper H100 are appropriate planned targets for the included native builds. Report the actual devices used, because memory capacity, clock and system differences may still confound a claim about architecture.

For each backend and shape, check each candidate result, warm it up, and shuffle configuration order within each round. Keep initialization and transfers outside the device-event interval. Batch 20 launches between two events, synchronize the end, and divide elapsed milliseconds by 20. Archive every batch mean with its phase, sample index and provenance. Batching stabilizes event resolution and still permits host submission gaps to influence spacing. Treat reported values as event-bracketed averages for this launch protocol.

Run five tuning rounds followed by nine confirmation rounds. Select each device's winner only from its five tuning samples. The confirmation phase evaluates the two winners and the remaining candidates without using those samples to update the selectors. A lower confirmation median for the transferred configuration can occur when the originally selected local configuration moves in the later measurement. Preserve the direction of the comparison; clipping such a result to zero discards information.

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

# Reproduce the available checks

The repository contains a compiled-edition draft, native CUDA and Triton collectors, the base-R analyzer, deterministic fixtures, CPU indexing checks and Lean proofs. On x86-64 the CUDA host program and both device architectures compiled with NVCC 12.8.93. Triton 3.3.1 emitted 36 cubins across the two targets, shapes and configurations. CPU geometry checks covered both indexing families including their tails. R 4.5.0 ran the four worked exercises. These are offline compilation, CPU simulation and synthetic analysis results, respectively.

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

The [CUDA C++ Best Practices Guide](https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/index.html#timing) explains event timing and how asynchronous launches affect host timing. The [Triton interpreter guide](https://triton-lang.org/main/programming-guide/chapter-3/debugging.html#using-the-interpreter) explains the CPU debug mode. The [Triton fused softmax tutorial](https://triton-lang.org/main/getting-started/tutorials/02-fused-softmax.html) illustrates row-oriented reduction and masked tile bounds. The [R median documentation](https://stat.ethz.ch/R-manual/R-patched/library/stats/html/median.html) states the sample statistic used in the analysis. The neighboring volume 19D explains why an exact integer argument does not justify arbitrary floating-point reassociation.

The draft's evidence directory records the exact commands, receipt versions, simulated cases and compilation outcomes. Lean checks the integer schedule and metric statements under the hypotheses listed in the proof map. It does not certify the GPU runtime or empirically measure device performance.
