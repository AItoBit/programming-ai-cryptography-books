import VersoManual
open Verso.Genre Manual

#doc (Manual) "The Polyglot Reproduction Lab" =>
%%%
authors := ["AItoBit"]
%%%

# Freeze the queue, move the runtime

One implementation of a broker looks faster. It may use a different virtual machine, one fewer serialization step or a more efficient queue representation. A benchmark cannot assign the difference to the language until those factors are inspected. We will construct one small first-in-first-out broker in Erlang, Elixir, Gleam and Scala, compare its behavior under the same protocol, and measure a checkpoint recovery on real processes. You need lists, processes, standard input and output, and enough statistics to read a sample median.

The scope is a single-client, in-memory FIFO observed through a newline-delimited local protocol. Push appends an integer from zero through 9999. Take removes the first item, or reports EMPTY. Snapshot returns all pending items in arrival order. Restore replaces the queue with a previously serialized list supplied by the supervisor. Invalid commands leave the queue unchanged. The test fixture sends canonical ASCII commands with one space between fields. This project studies process interruption and checkpoint recovery. There is no replicated log or remote network transport in the measured system.

# A queue with one logical order

The logical order is the list that would be returned by repeatedly taking a message. Store an explicit front list and a back list in reverse insertion order. Pushing puts the new value at the head of the physical back list. Taking from a nonempty front list removes its head. When the front is empty, reverse the back list once, move the result to the front, and continue. Values can repeat. Putting 9 into a queue of 9 and 4 leaves logical order 9, 4, 9. Confusing messages with a set would silently drop one of the two nines.

Reversal is linear in the number of elements moved. Across a linear sequence of queue operations, each element enters the back list once and crosses to the front at most once. Charge the reversal to the pushes that created the elements. This gives constant amortized work per push or take in the single-threaded loop, with an occasional linear take. The space requirement grows with pending messages. Snapshotting has linear cost because it materializes the entire logical order. The bound talks about the abstract sequence, while allocation, runtime garbage collection and the pipe protocol add distinct implementation costs.

Erlang uses OTP's queue module. Elixir uses the same module through the BEAM interop syntax. Gleam uses a two-list queue in typed code and a small Erlang adapter for line I/O. Scala uses the immutable Queue class on the JVM. Their similar deque abstractions reduce one source of mismatch. The protocol traces still matter because an adapter can silently handle empty input or error paths differently.

# From logical order to a proof

In Lean, define a queue's logical view as the front appended to the reversed back. `push_view` states that pushing adds exactly one item at the tail. Reverse distributes over a cons by moving the head to the end, and associativity completes the equality. `take_view` proves agreement with ordinary removal from the logical list. If the front list is nonempty, both descriptions expose its head. If it is empty, both depend on whether reversing the back gives an empty or nonempty list. `duplicate_items` and `empty_take` check important boundary examples.

The checkpoint stores this view, so `checkpoint_view` states that restoring it as a front list preserves pending order. The theorem is an equality of mathematical queue states, conditional on reading the exact saved list. It contains no assumptions about process crashes, Java classes, Erlang queue internals or persistence across a power loss. Those are separate empirical and systems boundaries. The laboratory drives all four real process interfaces, captures snapshot bytes and verifies that restoration has the modeled result.

# The crash boundary is part of the API

Push 10 and 20. Take once and observe 10. Snapshot now contains 20. The supervisor writes the snapshot to a temporary file, syncs the file, and renames it as the checkpoint. Next push 30 and see a successful acknowledgement. Interrupt the broker and start a new process with the saved checkpoint. The restored broker has 20 and then becomes empty. The acknowledgement for 30 preceded process death but occurred after the durable cut described by this experiment. The test captures that loss deliberately.

Sending 30 again from a client-controlled pending-work list could repair this case, but replay without identifiers risks duplicates at other failure points. A complete design would specify whether push acknowledgements require journal durability and how repeated submission is distinguished from distinct identical content. The snapshot experiment uses a process kill after a confirmed response, which makes the cut reproducible. It makes no claim about directory-level durability after machine failure or about concurrent publishers.

# An experiment with two runtime strata

Run each language using the same loopback-free stdio protocol and host processor affinity. Erlang, Elixir and Gleam use the same BEAM installation with one normal scheduler. Scala uses a separate JVM with one visible processor for its runtime heuristics. Compare the three BEAM implementations within one stratum. Keep JVM results descriptive. An apparent gap between the strata does not identify a language effect because the runtime, code generator, adapters and garbage collectors vary together.

Every measurement begins with process start and a snapshot request to record time until a ready reply. Warm up using the same shape, then measure synchronous push and take requests with replies delivered after each command. The published operation rate includes pipes, conversion, flush and reply tracing. It excludes startup and configured warm-up, measured separately. It is not a pure queue allocation microbenchmark. The depths change how many outstanding values are pushed before draining, while the data and sequence are common to all ports.

Rotate execution order across seven blocks and report a median and observed min–max for each language and depth. These observations share a virtual machine host. Process affinity limits migration but does not isolate the logical core from other work on the host. A range overlapping another language's range is evidence to inspect the raw pairs, and a nonoverlapping range still does not quantify uncertainty across different hosts. Preserve real failures and ordering changes rather than selecting a favorable trial.

# Laboratory

Run `bash code/check.sh` with the pinned Gleam and Scala toolchains, Erlang, Elixir and the JVM on Linux. The harness builds each language, tests the protocol, performs an actual kill-and-restart, and records the startup and post-warm-up rates for three depths. Read `data/protocol.json` for the exact commands and `evidence/samples.csv` for the observed measurements. Runtime versions are printed in `evidence/runtime.log`. Queue order is asserted for each reply, including during measurements.

## Exercises

**FIFO across reversal.** Push two values, take one, then append a duplicate of the value you just removed. Write the logical order before and after the next take.

**Invalid restore.** After obtaining a nonempty snapshot, attempt restore with an invalid value. Explain why clearing the queue before checking every value would violate the shared protocol.

**Crash cut.** Predict which values appear after restoring the checkpoint taken in the 10, 20 and 30 example. What condition would be needed to promise recovery of an acknowledged submission?

**Compare honestly.** Suppose Scala wins one workload while the three BEAM ports are close. Does that identify a better queue algorithm? Specify the smallest follow-up comparison that would support an algorithm claim.

## Solutions

**FIFO.** For 12 then 17, taking 12 and appending 12 gives 17 then 12. The next take returns 17. The sequence is in the exercised fixtures. `push_view`, `take_view` and `duplicate_items` justify the three parts of the model.

**Invalid restore.** The implementation decodes all values into a separate list before replacing the queue. An invalid element yields ERR and the next snapshot still contains the original pending items. All ports exercise this negative case and inspect the follow-up snapshot. The abstract `checkpoint_view` applies only when the exact list has been read.

**Crash cut.** Restore the snapshot containing 20 and drain it once. 30 is lost at this deliberately nonjournaled cut. `recovered_cut` checks the model, while the process logs record the actual killed exit status and the observed replies. A durable acknowledgement promise requires durable storage of the submission before acknowledging it, together with a recovery protocol that replays it.

**Compare.** Runtime and I/O layers are competing explanations. Hold the runtime, serialization and benchmark inputs fixed, exchange only the queue representation, then compare within that single setting. Inspect allocation and deque traces. A full cross-runtime replication can measure portability of the result but cannot substitute for isolation of the mechanism.

# Falsifiable research extension

For large bursts, does the occasional back-list reversal increase latency dispersion even when mean throughput stays similar? Instrument per-operation latency and note exactly which operations reverse a back list. Use a control that alternates push and take at depth one, then compare dense bursts under the same runtime. If latency spikes concentrate at reversals after controlling for allocator and GC events, that supports the queue explanation. If they track GC evenly across operations, the simpler reversal explanation fails. A single host experiment gives an initial within-host observation, while multiple independent sessions would be needed to claim a more general trend.

The primary references include the OTP queue and VM documentation, Elixir I/O, Gleam's typed Erlang interoperability, and Scala's immutable Queue. The README links exact toolchain artifacts and documents the proof, experiment and recovery scopes separately.
