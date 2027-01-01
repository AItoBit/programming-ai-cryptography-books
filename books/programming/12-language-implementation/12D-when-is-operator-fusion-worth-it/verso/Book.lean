import VersoManual
open Verso.Genre Manual

#doc (Manual) "When Is Operator Fusion Worth It?" =>
%%%
authors := ["AItoBit"]
%%%

# Draft · CUDA measurements pending

A compiler can combine two operations that visit the same array. The resulting kernel can reuse each intermediate value in a register. Is this transformation profitable whenever it is legal? We will derive a cost model, lower a two-stage example with MLIR, measure a CPU implementation and build both CUDA schedules. The CUDA profitability decision remains open until the held-out chains run on an authorized GPU. Prerequisites are arrays, unsigned integers, basic C++, and the idea that a GPU kernel launch queues work on a stream.

# Follow one word

The input is a vector of unsigned 32-bit words. Step j adds 3 plus j modulo the word range and then XORs with 9 plus twice j. For input 1 and j equal to 0, add 3 to obtain 4 and XOR with 9 to obtain 13. The next stage adds 4 to obtain 17 and XORs with 11 to obtain 26. The two schedules perform these computations in the same order for each element. The reference widens each addition to 64 bits before taking the remainder, so it exercises the wrap rule independently of the implementation's 32-bit addition.

The important agreement is between how each value is produced and how it is consumed. Staged execution visits the entire vector once per step. The fused schedule revisits one word for every step before moving on to the next word. Each consumer uses only the producer value at the same position. If the consumer also reads a neighboring word, that assumption fails. Two adjacent threads may progress at different rates, so a rewrite that reads an unfinished neighbor can return the wrong answer. The supplied scope deliberately excludes neighborhood operations, reductions, aliasing across positions and alternative floating-point evaluation orders.

# Establish legality before timing

The MLIR module contains a staged scalar function with two calls and a fused function that spells out the four arithmetic operations. Both take a runtime input. Convert the functions and arithmetic to the LLVM dialect, translate them to LLVM IR, and compile and link the object into the C++ harness. The exact comparison includes values near the unsigned wrap boundary. This path makes it possible to inspect which operations survived lowering. It establishes value agreement for the checked scalar functions on the CPU. It does not characterize the GPU launch schedule or memory traffic.

In Lean, `separate` maps successive stages across a list of inputs. `fused` folds the same stages over each individual word. The theorem `pointwise_fusion` holds for any lists of words and stage indices. With no stages, both lists are unchanged. For a nonempty list, first map the head stage across all words. The induction hypothesis moves the remaining stages inside each element. Composition of the two mappings then gives the fused order. The executable tests check the scalar MLIR and two C++ schedules against the reference. The theorem does not quantify over LLVM lowering, C++ memory layout or physical scheduling.

# Count the opportunity

Let n denote words and k the positive number of stages. Each stage reads and writes one four-byte word per position. Logical traffic for the staged schedule is 8nk bytes. If all fused intermediates stay local to the thread, its logical traffic is 8n bytes. Each eliminated boundary saves 8n bytes. For 129 words and four stages the numbers are 4,128 and 1,032, with a difference of 3,096. `extra_traffic` states that accounting for any number of eliminated boundaries. Memory transactions may differ from logical bytes because caches and write policies intervene.

Define L as a fixed launch latency in microseconds, B as effective bandwidth in bytes per microsecond, and e as additional fused cost in microseconds per element. Under identical effective bandwidth, the model favors fusion when its added cost is less than the removed launch cost plus the removed traffic divided by B. For one stage, both savings terms are zero. When e is large enough, fusion loses even though the output is correct. None of these parameters is a universal hardware constant. Estimate them on separately identified calibration workloads before interpreting predictions as hardware-specific.

The supplied GPU CSV prediction uses predeclared example constants of 4 microseconds, 320,000 bytes per microsecond and 0.00003 additional microseconds per word. That yields a falsifiable prediction only for that parameter choice. For example, the largest eight-stage chain predicts a saving of about 180.0 microseconds after charging the illustrated overhead. Those numbers are projections. If equal traffic under the same grouping leads to different timing outcomes, examine register use, occupancy and scheduling before reusing the formula.

# Measure without changing the question

Use the same vector, arithmetic and final check for both implementations. The GPU path uses one stream and 256 threads per block. Bounds checks cover irregular ends. Events enclose the sequence of kernels, and the synchronization is outside the interval recorded by the stop event. The output transfer and reference comparison follow the event. Allocation and host-to-device transfer are also outside the timed section. The resulting metric is elapsed device-stream time for the sequence. It does not estimate end-to-end application latency.

The code warms both variants and then alternates which runs first across nine paired samples. Record driver, capability, compiler revision and raw observations. Compare paired differences or ratios and report the range. Nine pairs from one process can describe within-process variability. They cannot estimate stability across boards, driver releases, clock regimes or independent sessions. For a tie policy, declare a resolution threshold before looking at the target data and count near ties separately. A benchmark may prefer staged execution despite correctly predicting lower fused traffic.

The CPU harness writes the same inputs and schedule alternation to its own CSV. It makes no predictions about GPU ordering from the host results. Different cache and vectorization behavior explains why the CPU analogue is useful for teaching but insufficient to answer the GPU question. Offline PTX records generated kernels and masks. Treat missing devices or drivers as an external blocker and preserve the runtime probe separately.

# Laboratory

Run `bash code/check.sh` with MLIR 19, Clang 18, GCC 13 and CUDA 12.8.1. The script assembles and runs the scalar MLIR path, records 45 CPU pairs, verifies rejection of a zero-sized input, and builds the CUDA executable and PTX. The README identifies GPU output and evidence paths. The five held-out shapes range from one short stage to deep chains with one-element tails. The one-stage case is a control. Do not choose the model constants again after inspecting their answers.

## Exercises

**A wraparound example.** Trace 1 through the first two stages. Then explain why an executable test should include the largest word even when all naïve tests agree.

**Boundary traffic.** Derive the logical byte count for four stages on 129 words. Explain when the count is an unreliable estimate of device memory bytes.

**A losing fusion.** At one million words and four stages, increase e to one microsecond per word. Does the illustrative model still favor fusion? Give the elementwise and launch savings and state which part requires measurement.

**Research question.** Do repeated high-register chains violate the equal-bandwidth assumption before a lower-pressure chain of equal logical traffic? Use a separately reserved calibration set. Inspect generated resource usage before timing. Measure predicted winners and disagreements across sizes and repeated processes. Abandon the registration-pressure explanation if disagreements persist at matched occupancy and shrink only when intermediate materialization is changed.

## Solutions

**Wraparound.** The intermediate is 13 and the result is 26. With input at the top of the word range, the first addition wraps before XOR. A widening implementation without the reduction would preserve a high bit outside the intended type. The C++ test calls each lowered MLIR function on six inputs. Both use the same compiled object. The Lean check is `two_stage_example`.

**Traffic.** The staged schedule accounts for three intermediate writes and reads between its input and output. Remove three pairs of four-byte operations per word. The model gives 3,096 bytes saved. Shared cache lines can absorb reads from earlier writes, so logical traffic is not the same as traffic measured at the device memory interface. `extra_traffic` and `one_stage_traffic` formalize the model's accounting.

**Losing case.** At the stated bandwidth, 24 million removed bytes save 75 microseconds and the three removed launches save 12 microseconds. The added million microseconds dominates both savings. The C++ test exercises this decision as well as the one-stage and no-extra-cost cases. `bad_extra_can_lose` gives a closed losing example in a scaled integer budget. Those examples bound what can be concluded from theory alone.

**Research rubric.** Release the raw event pairs and model parameters. Report which predictions changed after including resource counters. Confirm each output before analyzing times. A successful measurement campaign may find that the model is wrong for most held-out chains. That outcome is sufficient to revise the model.

# Primary references and limits

The LLVM 19.1.7 Linalg and Arithmetic documentation specifies structured operations and integer types. The NVIDIA CUDA 12.8 Programming Guide describes launch ordering and the Best Practices Guide describes timing with events and calculating effective bandwidth. The README records links, pinned tooling and commands. The current edition has a closed value model and a runnable device experiment. Its empirical claim on GPUs remains pending.
