import VersoManual
open Verso.Genre Manual

#doc (Manual) "Following a Request Across Services" =>
%%%
authors := ["AItoBit"]
%%%

# Make a slow request explain a fast one

Two clients ask for the same inventory item. The first query pauses inside SQLite. The second performs no artificial pause, yet its request still takes a noticeable amount of time. Which service consumed that time, and was the second query itself slow? This book builds three real HTTP listeners on one machine, records a distributed trace and separates waiting for a database permit from executing the SQL statement. You need basic Go, HTTP request handling and a simple SELECT statement.

The gateway forwards to the worker, and the worker forwards to the storage service. The storage service queries a one-row inventory table and returns the stored price. All three servers run in the same Go process on loopback, which makes the clock relationship explicit. Each HTTP hop is real. Clock synchronization between different hosts is outside the experiment.

# Carry identity over each HTTP hop

A trace ID groups spans that came from one request. A span ID names a particular operation. A parent ID records the immediate caller's span. A root span has no parent and creates a fresh trace. When an HTTP client calls the next service, inject the current trace context into its headers. The receiving service extracts that context before starting a server span. Starting it first would create another root and therefore lose the immediate parent relationship.

The experiment uses the W3C Trace Context propagator supplied by OpenTelemetry. The gateway, worker and storage each create one server span. The worker's parent is the gateway span and the storage span's parent is the worker span. The storage handler creates two additional spans as siblings beneath its server span. Neither sibling is a remote hop. The executable checks both trace identity and parent identity. It also checks that the workers and storage servers received their parent contexts remotely through HTTP. A matching operation name alone would not identify the correct request.

# Create a delay without measuring the wrong interval

Choose a semaphore with one permit and give it a scope around the SQL query. The database queue span begins just before attempting to enter the gate and ends immediately after acquisition. Start a fresh execution span after the gate is acquired. It encloses the call and scan of the actual SQLite query. The fixture price is seven, so both requests should return seven. The registered SQL function contributes zero to the result. Only the first request invokes its delay path.

A channel reports that the first request has entered the SQL function. The harness then launches the second request. The SQL function waits for the second request to reach the gate and pauses for a further thirty milliseconds before returning. Because the first request retains the permit, the second cannot start SQL until the first has completed its execution span. This controlled overlap makes waiting observable with a small fixture. It is stronger evidence than scheduling the requests with two arbitrary sleeps, which might leave them serialized by accident. The harness requires the first SQL duration to be at least the requested pause and the second queue span to exceed half that duration threshold. Both bodies must still be seven.

# Distinguish elapsed time, waiting and overlap

Suppose an operation arrived at time two, acquired its resource at time 32 and finished at time 33 on the same clock. Its wait is 30 and its execution is one. Their sum equals 31 in the idealized adjacent-interval model. In the actual trace, two span boundaries may have a small unmeasured gap due to instrumentation and scheduling. The sum of the measured non-overlapping phases can then be slightly smaller than the enclosing interval.

An enclosing server span overlaps its child work because it remains open while awaiting a response. Summing parent and child durations would count that wall time multiple times. The declarations in `lean/Trace.lean` separate these ideas. `split_time` requires ordered boundaries and a common acquisition endpoint. `siblings_sum_le_parent` permits a gap between the phases and proves an upper bound under ordered endpoints. Both use exact natural-number clock coordinates. They do not imply that arbitrary timestamps from different hosts can be subtracted.

Across requests, the fast request's queue can overlap the slow request's execution. That overlap is the explanation of the delay, not a double-counting error within a single request. The recorded CSV retains complete trace and parent IDs and the start and end time of each span. Measure durations with the monotonic component of Go's time values. The exported epoch coordinates are useful for drawing intervals within this local experiment. The duration field retains the measured interval even if an external viewer parses the coordinates differently.

# Verify the model and report limits

The Lean declaration `chain_continuity` proves that the second child preserves the root trace ID and records the first child's ID as its immediate parent. The theorem `separate_requests` assumes that roots have distinct IDs, then proves their children retain that distinction. It does not establish an ID randomness property, which is unnecessary for the local comparison. The runtime checks observe distinct root IDs, the expected tree shape and eight child-parent edges across the two trace trees.

The gate stores one permit and serializes the job at the storage layer. Each request contributes five spans and the exporter stores a record per span. The collector therefore takes linear space in the number of requests in this fixture. Resource use in production depends on sampling, error handling and exporter design. Go goroutines can be scheduled differently across trials, and the test records a single controlled overlap rather than a distribution of real service latencies. The thirty-millisecond value is configured input. The times in the CSV are measured outcomes.

# Exercises

**Recover the parent graph.** Give the three server spans and identify the parent of the storage span. Explain which identifiers should remain equal as the request moves.

**Partition elapsed time.** Use the arrival, acquisition and finish example to compute both pieces. In the trace, pick the fast request and compare its queue span with its SQL execution span.

**Remove the wait in the model.** If a permit is already available and arrival equals acquisition, derive the contribution of the queue interval. Explain why the measured interval in a real program may still be slightly positive.

# Worked solutions

**Recover the parent graph.** The root is gateway, followed by worker and then storage. The storage span's parent is worker, and all three span contexts have the same trace ID. `first_exercise` checks one concrete model with root, worker and storage IDs ten, eleven and twelve. The Go comparison asserts corresponding parent edges from both live HTTP traces.

**Partition elapsed time.** The two pieces are 30 and one. `wait_exercise` checks the exact arithmetic, and `split_time` proves the general rule. Run the experiment to see the second request waiting while the first executes; the output prints both measured values in microseconds. SQL is called only after the permit is acquired and returns the same price.

**Remove the wait in the model.** Subtracting equal arrival and acquisition endpoints gives zero. The remaining interval contains the execution. `no_wait_exercise` checks this boundary. In an actual handler, timestamp calls, locking and scheduling can have a nonzero measured cost even for a permit obtained without blocking. The slow request's first acquisition supplies the uncontended observation for this run.

# Ask whether the explanation survives a change

Would raising the connection permit count lower the second request's queue time under the same scripted overlap? Repeat the experiment with separate SQLite connections to a shared fixture and keep the injected delay and requests fixed. Check for lock contention in SQLite as well as waits at the application gate. One result with a smaller queue interval and a longer SQL interval would show why the first queue measure alone cannot establish a faster system. A repeated experiment with varied orders and a fixed clock boundary would make stronger claims testable.

Run `bash code/check.sh` and inspect the recorded spans. The [OpenTelemetry Go documentation](https://opentelemetry.io/docs/languages/go/instrumentation/) defines tracing primitives and the [W3C Trace Context specification](https://www.w3.org/TR/trace-context/) defines propagation across the HTTP boundary.
