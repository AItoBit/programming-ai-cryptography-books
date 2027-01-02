import VersoManual
open Verso.Genre Manual

#doc (Manual) "Design a Library That Can Change" =>
%%%
authors := ["AItoBit"]
%%%

# Start with the change you want to make

A room reservation system starts out with an in-memory collection. The first time its process restarts, the scheduler loses tomorrow's bookings. A database can preserve them, but introducing an SQL dependency into every caller would make the next change harder. This experiment builds a reservation service in Java and TypeScript. Each implementation uses a small storage interface and interchangeable memory and SQLite stores. The same booking script drives all four combinations. You need basic classes, integer comparisons and enough SQL to read a table and a filtered query.

An accepted booking has a global ID and describes a room over a half-open interval. The start belongs to the interval and the end belongs to the next available instant. We use integer minutes between zero and one hundred thousand. Equal endpoints are invalid. A repeated ID is refused even for a different room. Cancellation frees the interval and ID. Listing returns the active IDs for one room in lexical order. Deterministic ordering is part of the external contract.

# Derive the overlap rule on paper

Book a room from minute zero to minute ten. A second booking from ten to twenty is permitted. The first interval stops just as the second starts. Move the second start to nine and the bookings share one minute. Two nonempty half-open intervals intersect exactly when each starts before the other's end. If the first starts at or after the end of the second, they cannot share any point. If both inequalities hold, the larger start is below the smaller end and is itself a shared point.

The rule also names the resource. Equal times in two separate rooms are independent. The identity rule is separate: reusing the same ID is refused even when its times and room otherwise fit. Keeping both rules visible helps when a later requirement adds recurring series or swaps room identity for a composite key.

In Lean, `clash` implements the two strict comparisons with room equality. `touching` and `different_room` prove useful boundary properties. `fits` scans an existing list for a clash or duplicate identifier. When it accepts, prepending the new booking preserves `invariant`. A refused operation leaves the original list intact. `accept_preserves` states that case distinction explicitly. The proof models atomic insertion once the input has passed validation. The executable tests investigate adapter operations, process restart and competing writers.

# Put the invariant at the operation boundary

The application parses commands and delegates reserving, cancelling and listing through the storage interface. Reserve is a single operation. Exposing a public availability check followed by a separate insertion would let a second caller write between the two actions. Both implementations make the decision together with the write. The memory backend runs the operation synchronously in one process. A later concurrent memory adapter would need a lock or equivalent serial execution at this boundary.

SQLite provides transaction control for the durable adapter. Begin an immediate transaction before checking for matching rows. If the operation has acquired the write transaction, another writer must wait or fail before it can acquire its own. Evaluate the overlap and identity query while that transaction is held. Commit the insertion or release the reservation on conflict. A second writer that was waiting then sees the committed first result. The busy timeout bounds how long the native connection waits for the lock. Persistent lock exhaustion raises a database error rather than proving a booking conflict.

The schema keeps the ID primary key and validates ordered endpoints. The overlap rule depends on multiple rows, so the booking query and insertion implement it as a transaction. Other programs writing directly to the table would have to respect the same rule. Prepared bindings carry names and numbers as values. Serialize only the results required by the shared command vocabulary.

# Compare the adapters

The suite first tests an empty room, an adjacent reservation, an interior conflict and the same time in another room. It then tests duplicate identity, rejects invalid ranges, cancels an entry and checks reuse. After closing and restarting each executable, compare what the adapter remembers. The durable adapter has the saved IDs. The new memory store is empty by its specified lifetime. The observation table includes both outcomes. Reserving exactly at the last allowed boundary has its own case.

The SQLite experiment starts two processes that attempt different IDs over the same room and interval. Each trial asserts one booked result, one busy result and a final listing with the winner. Both languages run the experiment. The observed trials and transaction design support the intended operation boundary. A small number of trials cannot describe contention rates, filesystem durability after a machine failure or the behavior of external writers.

For n active bookings the memory store uses linear space and at most linear work to scan conflicts. Sorting k results takes O of k log k comparisons after filtering. SQLite stores orders and pages on disk and can use the room index for selected queries. A worst-case scan can still inspect linearly many candidates, and writes may wait behind another transaction. This lab measures outcome correspondence. Put timed workloads, contention distribution and index plans in a separate experiment before discussing comparative performance.

# Reproduce the system

Run `bash code/check.sh`. The driver compiles both applications, feeds the declared scenario into all adapters and saves exact observations. The SQL schema is shared. The code reports the actual SQLite version in each runtime. The Java dependencies are pinned by the CI recipe; TypeScript compiles against pinned Node types and runs on the Node SQLite API. In Lean, the matching fixture properties apply only to the abstract booking list. Their links and rebuild commands are in the README.

## Exercises

**Edges.** Decide whether an existing interval from zero to ten conflicts with a new interval from ten to twenty. Next start the new booking at nine. Explain the difference.

**IDs.** Book the same ID in a second room. Predict the outcome and name the check that applies before a conflicting write.

**Restart.** After a successful reservation, restart each backend and list the room. Which lifetime does each adapter promise?

**Atomicity.** Describe an interleaving that would allow two overlapping bookings if checking and insertion were separate operations. Explain the effect of starting the transaction before the check.

## Solutions

**Edges.** The first pair is adjacent and the strict inequality fails, so both can be accepted. Starting at nine satisfies both overlap comparisons. The executable fixture and `touching` and `interior_rejected` verify the two cases.

**IDs.** The repeated ID is refused, including across rooms. The shared fixture tests that behavior. In Lean, `different_room` eliminates interval interference and `duplicate_rejected` verifies the independent identity guard.

**Restart.** The durable backend reloads the existing rows. A new memory process starts with an empty map. The same restart commands validate both observations. The abstract invariant applies to the saved state or the empty initial state by its own hypotheses.

**Atomicity.** If process A checks, process B checks, then both write, each could observe an empty room at its check. With an immediate write transaction, only one process can hold the decision boundary. The other observes the committed booking when its turn comes. The repeated two-process tests confirm the outcomes on the tested setup, and `accept_preserves` proves preservation for each atomic abstract transition.

# Research question

When does a room-first index improve a booking workload enough to justify write overhead? Freeze trace data with several room concentrations and booking lengths. Compare the same request sequence with and without the index under a fixed busy-timeout and transaction policy. Inspect query plans, elapsed time distributions and cases where candidate scans remain large. A result whose speedup disappears under all predefined holdings would refute the performance claim for that workload. Prioritize correctness at shared endpoints and under contention before collecting time.
