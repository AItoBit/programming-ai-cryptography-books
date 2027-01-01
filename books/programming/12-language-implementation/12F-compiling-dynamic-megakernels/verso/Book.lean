import VersoManual
open Verso.Genre Manual

#doc (Manual) "Compiling Dynamic Megakernels" =>
%%%
authors := ["AItoBit"]
%%%

# Draft · Device timings pending

A graph contains a short chain, a fork and a join. Launching a kernel for each frontier is a simple way to honor its dependencies. The host submits the next frontier only after the previous launch has been ordered on the stream. Could a kernel that stays resident for the full graph finish sooner? We will build both schedules, derive their dependencies from runtime input, and agree on a numerical test before comparing them. You should know arrays, directed graphs, CUDA blocks and enough MLIR to follow a function with scalar SSA values.

The runtime graph description gives a list of parents for every task and a width for all its rows. Tasks need not arrive in dependency order. A task takes the same column from each parent, adds those words to its own seed, and stores one word of its output row. The seed is 17 times the task ID plus the column. Arithmetic wraps at the 32-bit boundary. There are no dependencies between columns. It is that property, rather than the topological sort alone, that permits persistent blocks to advance independently.

# Check the graph before compiling it

Track the number of unpublished parents of every task. Build an outgoing adjacency list while validating parent IDs and fan-in. Initially, the next frontier contains every task with zero parents. Assign the entire frontier to one level and remove its outgoing edges. Tasks whose counts just reached zero belong to the next frontier. Sorting each next frontier gives a deterministic order. If work remains when the frontier is empty, a directed cycle remains. A vertex in any nonempty acyclic residual subgraph has no predecessor inside that subgraph, so in the acyclic case progress cannot stop early.

In the five-task diamond, task 1 is the only root. Tasks 2 and 3 take its output. Task 0 then joins tasks 2 and 3, and task 4 reads tasks 0 and 2. Task numbering alone would start with a join that has no available inputs. In column zero, the outputs ordered by task ID are 119, 17, 51, 68 and 238. The parent edges of task 4 describe reads in two earlier levels. The compiler keeps parents in compact offset and index arrays and emits a schedule whose level endpoints bound each contiguous batch.

Constructing and traversing the adjacency structures costs O(V + E), with V tasks and E edges, before sorting the ready lists. Sorting all frontiers contributes at most O(V log V). Each node for each column induces one output and one input read per declared edge, so the total abstract work is O(W(V + E)) for width W. A chain of length V has V frontiers. A graph with all roots has one. Neither expression predicts throughput without the mapping to blocks and memory.

# Why the schedules give the same result

The staged implementation submits one kernel per level on one stream. At the start of each launch, every parent belongs to an earlier level. CUDA in-order stream execution ensures those writes are complete before the next kernel begins. Each block covers one tile of columns and one task of the level. The persistent CUDA launch instead assigns a tile of columns to a block for the entire graph. It walks the same ordered frontiers and reaches the barrier after each level, with inactive lanes still participating on partial tiles. No other block owns those columns. Using neighboring columns as parents would invalidate that proof and require a new synchronization design.

Triton also provides a staged grid and a persistent grid. The latter uses a topological list of tasks and a masked column tile. Each lane reads its own previously written columns. The code does not implement a cross-block queue, arbitrary gather, or dynamically expanding graph. A dense multiply feeding a later task would need a different design. Graph shape is dynamic between calls. The compiled loop bounds and offsets are arguments in both GPU variants.

For the value argument, induct on emitted levels. Every root depends only on its seed. If all earlier rows are correct, every row of the current frontier reads exactly the parent values in the recurrence and adds the same seed. Thus all rows in that frontier are correct. Add the per-column ownership condition to apply the same proof to independent persistent tiles. The Lean model `scheduleOK` describes the ordered dependency contract. `legal_head` and `legal_tail` expose the invariant for arbitrary accepted schedules. Lean checks the diamond values and rejects the forward reference. It does not formalize CUDA events, Triton lowering or the complete Kahn implementation.

# Inspect the MLIR, then execute it

The scalar MLIR reference emits one function per graph. For a runtime column, every task becomes an SSA expression with explicit parent names. The eventual sum of the outputs is a reduction for inspection. The emitted LLVM dialect and LLVM IR are retained. Clang links the functions into a shared object, and Python calls it for every column of all three workloads. A memoized recursive reference computes each row from the input parent lists rather than walking the submitted levels. Comparing the sum exercises the whole generated data path. It could miss compensating row errors, so both GPU collectors compare every cell directly. Offline CUDA and Triton logs identify generated instructions and do not establish that a physical device ran any of them.

# Price the avoided launches and the schedule

With N levels, the staged path submits N kernels while the persistent path submits one. In a fixed launch-cost model, `saved_launches_budget` splits the staged launch cost into one launch plus the N minus one avoided launches. Charge persistent overhead separately. It includes walking levels or task indices, barriers in the CUDA design and possibly fewer independent blocks in a wide frontier. Register pressure and the memory traffic per task can alter the tradeoff.

Record the time to build the CPU schedule before measuring the GPU kernels. If one graph is used repeatedly, amortize schedule construction over the number of uses. If a graph changes on each invocation, include that cost each time. CUDA and Triton collect device-stream elapsed time in their own processes. They use different launch paths. Compare staged and persistent within each backend and keep transfer, reference checking, startup and compilation outside that interval. To describe end-to-end latency, add separately timed setup and transfers or measure the full operation in a second experiment.

The protocol alternates run order and retains nine pairs per graph after warm-up. Median paired ratios summarize direction. Report the min and max pairs and the GPU, driver, target, tool versions and request sizes. The validation scripts emit raw pairs for an actual device, and the host-only CI retains its driver probe and compile output. The chapter's performance question remains untested where no device is available.

# Laboratory

Run `bash code/check.sh` with MLIR 19, Clang 18, CUDA 12.8.1 and Triton 3.3.1. The script retains ordered graphs, 33 host schedule timings, emitted MLIR and LLVM IR, and offline GPU code. It checks cycles, invalid parents, repeated parents, an empty graph, and a malformed device schedule. For physical execution follow the README. Build for the native architecture, hold the graph and stream constant, and run both backends on an authorized device.

## Exercises

**Dependency order.** For the diamond, put task 0 first as an intentionally bad order. Explain what read has no producer. Generate the valid sorted levels.

**Irregular width.** For 257 columns and tile width 128, count the blocks and the active lanes in the last block. Decide whether inactive lanes should skip the CUDA barrier.

**Launch budget.** For a seven-level graph reused twenty times, how many launches does the persistent schedule avoid? Explain why that count is not a timing result and when the graph build should be charged repeatedly.

**Research question.** Holding task and edge counts fixed, does a taller graph favor persistence even when frontier width changes? Construct separated graph families that vary height, out-degree locality and columns independently. Compare paired times and emitted resource usage on the same device. If height predicts wins even when the number of runnable independent blocks shrinks, the launch explanation gains support. If low occupancy reverses those wins, include it in the model.

## Solutions

**Dependency order.** Tasks 2 and 3 are unavailable to task 0. The safe levels are 1, then 2 and 3, then 0, then 4. The generated schedule and exact column-zero values are checked in Python, `diamond_legal` and `diamond_column_zero`. `forward_parent_rejected` checks a closed invalid schedule.

**Irregular width.** Three blocks are required, with one active lane in the last. All lanes should reach the block barrier even if their column memory operations are masked. The 257-column fixture and `irregular_width` exercise the boundary. The compiled CUDA code places the barrier outside the active-lane branch.

**Launch budget.** The staged path submits 140 kernels and the resident path submits 20, saving 120 launches. Time still depends on launch overhead, device scheduling and memory traffic. Rebuild the schedule in the timed path when each input has a fresh topology. Use one build amortized over twenty executions when reuse is permitted. The count is an instance of `saved_launches_budget`; the host timing in the evidence directory measures only the schedule construction. The Lean declaration `saved_twenty_runs` and the analysis self-test check the closed count.

**Research rubric.** Preserve workload graphs, the compiled variants, schedule construction data and timings. Compare legality and numerical results first. A result in which both variants tie is meaningful if the interval and measurement resolution are recorded. No observation can be inferred from the offline PTX alone.

# Primary references

The NVIDIA CUDA 12.8.1 guide defines stream ordering and block barriers. The pinned Triton 3.3.1 example on persistent matrix multiplication discusses a different reuse pattern. Gupta, Stuart and Owens give experimental cases where persistent threads help or hurt. Project links, versions and scope are in the README. The CPU tests and offline builds are measured or executed in their stated environments. The device profitability results are pending.
