import VersoManual

open Verso.Genre Manual

#doc (Manual) "Build an LLM Inference Engine in Rust" =>
%%%
authors := ["AItoBit"]
%%%

29M · Draft pending CUDA execution. Build a single-head autoregressive decoder with a paged key-value cache and token-boundary admission. Verify it against a dense Python oracle before measuring a mixed CPU workload. The model is small enough to rebuild analytically. Its outputs are token IDs rather than fluent text.

# Begin with the prefix contract

An autoregressive service sees a prompt, emits one token, and then chooses the next token from the longer prefix. Busy services process unrelated prefixes of different lengths at the same time. They need to preserve each request's history while reusing memory as requests finish. This chapter assumes familiarity with arrays, dot products and basic Rust ownership. No pretrained checkpoint, dataset download or accelerator is required for the CPU path.

Use a vocabulary of eight integer IDs and a four-dimensional state. The input vector for a token at position p is a deterministic function of both the token and p. The fixed projections, also deterministic, map each input to a query, key and value. The query belongs to the last input token. Its dot product with each key, divided by the square root of four, gives an attention score. The attended state is the softmax-weighted average of the values. An output projection reads the input plus that attended state and gives eight logits.

At each step, select the highest logit, choosing the lowest ID when there is a tie. Stop when the request's token budget is used. The service exposes the full logits before greedily choosing a token. Matching only the chosen ID would miss errors that happen to leave the winner unchanged. Matching only the first step would miss errors in the cached history.

```
prefix tokens -> positional input vectors
last input -> query and residual
all prefix inputs -> keys and values
scaled scores -> max-shifted softmax -> weighted value
residual + weighted value -> eight logits -> next token
```

The implementation uses f64 on the CPU. If the score list is finite and nonempty, let m be its maximum. Subtracting m scales each exponential by the same positive factor. Cancelling that factor between numerator and denominator preserves the mathematical softmax. Every shifted score is at most zero and at least one is zero, so the denominator contains a one. This argument supplies a numerical design. The Lean project treats routing and scheduling, while Python checks the floating-point implementation against an independently accumulated calculation.

# Reuse keys and values at their original positions

A dense oracle recomputes all prefix embeddings and their projections at every step. This is simple enough to read and useful for testing. It does unnecessary work: once the model has formed a key and value for a fixed token and absolute position, a later query needs their values again. They depend on that token and position alone in this one-layer model. Rust therefore appends the current key and value once and preserves all earlier entries.

Use fixed-size pages with two token slots each. Each request owns a logical page table. Its entry at logical page p identifies the physical page that holds logical token positions 2p and 2p plus one. For positive page width w and token position i, division with remainder gives logical page i divided by w and offset i modulo w. The read then looks up the physical page in the table. A live-length counter prevents reads of uninitialized slots in the last page.

For append, first calculate the offset at the current length. If it is zero, consume a free page and append its ID to the request table. If the pool cannot supply a page, return an error before increasing the logical length. Otherwise write the slot and increment the length. For release, take ownership of the whole sequence, clear all of its pages and return the physical IDs to the free list. Rust uses a moved sequence to make a second release unavailable on the normal path. This is a single-threaded engine. There is no concurrent mutation, shared prefix or hidden page eviction.

```
page width = 2
logical page table = physical pages 2, 0
position        0  1  2
physical slot   4  5  0
```

The page proof decomposes a position into quotient and remainder and derives uniqueness by reconstructing the original position. Given an in-range logical page, `address_exists` shows that reading its table entry yields the expected flat physical address. `lookup_preserves_order` lifts the pointwise storage invariant to the full prefix. The hypothesis is explicit: every live physical cell must store the reference entry. This theorem does not establish that a Rust allocator or a CUDA runtime implements that storage invariant. The Rust tests exercise append, interleaving, capacity failure and release, and the CUDA fixture tests a noncontiguous table when a GPU is available.

## Exercise 1 · Recover chronological order across two pages

For the page table above, put values 10, 20 and 30 in physical slots 4, 5 and 0. Read the logical prefix of length three. Why must the read ignore slot 1?

Solution. Logical positions zero and one visit the two cells of physical page two. The third position visits the first cell of page zero. Its second cell is beyond the logical length. The expected sequence is 10, 20, 30. The Lean computations `exercise_page_crossing` and `exercise_cache_value` check this trace. The Rust test `interleaved_pages_and_capacity_rollback` separates the first and second pages with another request and verifies that the first request still reads its values in order. Python generates an attention fixture that uses precisely this address pattern, with numeric vectors in place of scalars.

# Refill a slot at a token boundary

A scheduler keeps a FIFO queue of waiting requests and at most B active requests. At the start of a tick, admit from the queue until the active set is full or the queue is empty. Prefill the newly admitted prompts to form their attention histories. Then advance the active requests by one output token each. Requests that exhaust their budgets release their pages. At the next tick, freshly admitted requests can use those pages while other sequences continue decoding.

This is continuous admission in a teaching engine. Each tick processes one token per active request, in a sequential Rust loop. The model has no tensorized batch kernel, asynchronous server, priority scheduling, deadline, cancellation, or preemption. Prefill can dominate a tick because long prompts are admitted in full. Calling the schedule continuous does not imply improved CPU throughput.

Every admitted request has a positive remaining budget. A tick decreases the total remaining budget by the number of active requests. Removing a zero cannot increase the survivor count or change that total. Adding queued work transfers existing requests and budgets from the queue. For a finite queue and positive slot capacity, every tick with unfinished work admits or advances a request, and the sum of all unfinished budgets decreases. There is a separate bounded-pool error path. Termination with a complete result assumes no pool exhaustion.

## Exercise 2 · Refill without waiting for a whole group

Take two slots and three requests in arrival order, with generation budgets 3, 1 and 2. Which requests produce output at each tick? Compare to a scheduler that waits for the whole original group before admitting a replacement.

Solution. At tick zero the first two requests produce one token each. The short request finishes and the third enters at tick one, alongside the first. Both surviving requests finish on tick two. Waiting until the first group drains would delay the third request until tick three. The test `vacant_slot_is_refilled_at_a_token_boundary` checks all six emitted pairs of tick and request ID. Lean's `progress` accounts for one step per positive budget, `survivors_fit` bounds occupancy and `exercise_refill` calculates the transition on this example. These are counts of logical ticks. Their durations depend on prefill and prefix lengths.

## Exercise 3 · Exhaust the page pool without corrupting a live request

Use three pages. Append one entry for A, one for B, and then two more for A. Fill B's already allocated second cell and try a third B entry. Which prefix changes? Show what happens if B then completes.

Solution. The first entry for A owns physical page zero and B owns page one. A's third entry owns page two. B can fill its second cell but has no page for its third. The failed append leaves B's length at two and the checked caller receives an error. A remains intact. Releasing B returns page one and clears both entries. The Rust regression checks these observations. In Lean, `exercise_one_token` verifies removal when a request's last step has completed; the addressing proof covers the remaining live positions. The physical allocator's failure path is checked by code tests and is outside the abstract formalization.

# Validate before timing

Run the dense Python oracle against the Rust trace. Python independently recomputes projections and uses compensated summation for the scores and output. For each step, compare all eight logits within an absolute tolerance of one times ten to the power minus ten. This tolerance is above the observed rounding discrepancy and still small for these bounded logits, and the test also requires an identical greedy output. It does not transfer to other dtypes or models.

The checked corpus has one mixed workload and seeded additional prefixes. Three active capacities on the mixed workload and the additional cases yielded 309 compared output steps, or 2,472 checked logits. Negative tests reject nonpositive budgets, invalid token IDs, duplicate request IDs, excessive lengths and a deliberately undersized pool. The harness checks that each request produces exactly the specified number of output steps and that each tick respects the number of slots. It does not independently implement the entire scheduler.

Only after agreement does the harness collect the 31 CPU samples in the supplied run. Each timed repetition begins inside the Rust process and includes construction of the pool, prefill, scheduling, projections, attention and building the result trace. It excludes child startup, console output, Python validation and transfers. Each repetition completes 54 generated tokens. The published data give individual run durations rather than inferring a distribution from a mean. Use the median and range as descriptions of this run. Repeated loops in one process share the machine's thermal and scheduling state; they are not independent replications or a reliable way to claim a tail percentile.

## Exercise 4 · Tell a correct result from a persuasive time

Run the harness. Explain why printing one winning ID or taking an average of CUDA compilation times is insufficient. Which device result would actually test the supplied CUDA implementation?

Solution. The oracle checks every component before the timing function starts. A tie should choose the lowest ID, as the Rust test and `exercise_first_tie` demonstrate. The device fixture sends a query, physical key/value pages, the logical table and independently computed context. The CUDA kernel should return four components agreeing within the same tolerance. A native run verifies the compiled code against that fixture. An allowed compile or a denied driver initialization only checks setup. The CUDA program deliberately uses one thread so that the lookup and reduction can be inspected. It is a correctness companion, not a batched performance competitor.

# Understand the costs and the remaining experiment

For sequence length T, state dimension d, and vocabulary size v, one uncached forward recomputes T projections at order T times d squared. The cached version makes one projection set at order d squared and scans all live keys and values in order T times d. Logit projection costs order v times d. Both implementations pay for attention over the prefix. Paged storage changes allocation and indexing rather than eliminating the scan. Greedy selection is linear in v.

A sequence with T live tokens occupies the ceiling of T divided by page width pages. At most one partially filled final page per sequence contributes slack. In this single-head model one fully allocated page holds page width times two times d stored f64 key/value components, plus owner metadata and the Rust representation overhead. A contiguous cache can be simpler for small predictable requests. The page-table design is useful here because it permits reuse without copying the surviving history when neighboring requests finish.

A refutable follow-up asks whether small pages reduce failed admissions at a fixed token capacity under mixed prompt lengths. Compare page widths with the same generated requests, precision, acceptance rules and memory budget. Predict less tail slack at smaller width. The competing prediction is that extra page metadata and poor locality erase the benefit in wall-clock cost. Measure admitted requests, per-request time to first token, time between subsequent tokens and aggregate throughput in independent repeated runs. The included traces measure only total CPU workload duration. Actual CUDA correctness for the page-lookup companion remains pending access to a CUDA device.

# Reproduce and read further

The repository includes the deterministic requests, code, Lean declarations, raw CPU samples and evidence logs. Follow the README to run cargo tests, compile the release binary, compare with Python, build Lean, and compile the CUDA fixture. Use Python 3.12 and Rust 1.85.1 to reproduce the recorded software environment. The CUDA companion compiled with NVCC 12.8.93 for SM80 and SM90.

Kwon and colleagues' [PagedAttention paper](https://arxiv.org/abs/2309.06180) explains paged KV allocation in vLLM. This lab implements a small logical page table, but does not reproduce that system's kernel, page sharing or performance. Yu and colleagues' [Orca paper](https://www.usenix.org/conference/osdi22/presentation/yu) studies iteration-level scheduling. The tick-level admission example illustrates that idea in a sequential CPU model. The source and proof map specify the exact boundary of each observed result.
