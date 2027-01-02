import VersoManual
open Verso.Genre Manual

#doc (Manual) "Measuring the Price of a Service Boundary" =>
%%%
authors := ["AItoBit"]
%%%

# Keep the business operation fixed

A small catalog application quotes a price for an item and quantity. Its pricing code starts inside a Java server. Later the same calculation moves behind a Go service. The original handler still validates input and looks up prices in the same SQLite database. This experiment measures what changed at the public request boundary. You need HTTP request basics, an integer representation of money, prepared SQL queries and enough statistics to read a percentile.

The public quote endpoint accepts a known SKU and an integer quantity between one and one hundred. Before the change experiment, quantities of three or more receive a discount of one tenth of the subtotal, rounded down to a whole cent. A missing item produces HTTP 404 and invalid quantity produces HTTP 400. If an isolated price worker is unavailable for an otherwise admissible request, the front end produces HTTP 503. Bind both servers to loopback for the laboratory and start the worker separately in split mode.

# Derive a fixture and its proof

Tea costs 125 cents. Three items give 375 cents before discount. One tenth, rounded down, is 37, leaving 338. On a valid request the SQL reader binds the SKU as a value and reads one integer price. The service version sends that integer and the validated quantity to the same pricing formula in Go. With a healthy worker and exactly the same arithmetic the result should remain 338. Exceeding the allowed quantity is rejected before the SQL read or downstream call.

`available_equivalent` proves equality of the two quote models when the price worker is available. Both map the same pricing formula over the same optional catalog lookup. `never_above_subtotal` proves a basic invariant. In the discounted branch, subtracting a natural number from the subtotal cannot increase it. The other branch returns the subtotal directly. `missing_item` establishes the missing-data case in the mathematical model. The executable harness separately checks HTTP statuses and valid result bodies. Network delivery, database execution and wall-clock performance lie outside these proofs.

# Move the boundary and hold the mix fixed

Both modes use the same Java handler, SQL rows, public transport, request generator and loopback network. The split mode adds an HTTP round trip and a separate Go process for the calculation. Timing starts before sending a public request and ends after reading the whole response. Exclude fixture construction, server startup and the declared warm-up. Keep the same connection to the Java front end within a run. Both runtimes use their normal connection behavior for the rest of the path. This comparison captures the complete treatment, including encoding, second transport and runtime differences.

Run five pairs of blocks. Alternate which architecture runs first and use the same request mix in each block. Preserve the eight-event sequence, including bad quantity and absent item. The published tail value uses the nearest-rank ninety-fifth percentile over the measured requests. Report the range of block p95 values to show run-to-run variation. The pooled median additionally describes a typical observation. Neither statistic estimates the behavior of separate hosts or a production population from this single CI environment. The measured mix has intentionally client-invalid cases, so its non-2xx rate must be read alongside the status code and scenario.

# Add one real failure

After observing a valid quote, stop the Go worker process. An otherwise correct request now gets a 503. A missing SKU still gets a 404 because the Java front end resolves it before requiring the worker. The protocol distinction helps callers decide whether retrying could make sense. This test exercises a real stopped process on the experimental host. It is kept outside the latency blocks because injecting a failure into only one of them would change the workload mix and obscure the original comparison.

The remote model's unavailable branch returns no quote, as stated in `unavailable_fails`. This theorem is about a declared contract. Its relation to 503 is checked by the test that terminates the worker and submits the post-failure requests. The model excludes retries, failover and long-lived caches. If the service were to add those features, the experiment would need an explicit treatment for each.

# Compare one actual source change

Raise the discount threshold to four. In a temporary copy of each architecture the lab changes the one named condition, rebuilds its pricing implementation, and tests quantities three and four. It records the unified diffs and counts one file and one changed line per architecture. The deployment units differ even when the source diff size ties. The modular change rebuilds and redeploys Java pricing. The split change rebuilds the Go worker while reusing the Java front-end contract. File and line counts are an explicit proxy for this task. They omit review time, service coordination, schema migration and on-call burden.

`threshold_witness` verifies the changed quantity: 338 becomes 375 when three no longer qualifies. `threshold_control` checks that four retains the discount. The change experiment exercises both quantity fixtures against both rebuilt implementations. Choose a change request before inspecting numbers so an unusually favorable example does not stand for all maintenance.

# Laboratory and interpretation

Run `bash code/check.sh` with JDK 17, Go, Python and the declared SQLite JDBC dependencies. Read `evidence/requests.csv` for raw per-request observations and `evidence/summary.csv` for tails and failure counts. The exact CPU and compiler versions appear in the runtime log. Use p95 differences between paired blocks as a comparison of these local server implementations. One closed-loop client and five pairs can locate a large effect in this setup. A short report should retain negative or inconsistent results instead of attributing all differences to architectural isolation.

The SQL lookup has an indexed key and the application holds only a bounded request path and fixed-price body per request. Under an indexed lookup of n catalog entries, the SQL lookup has logarithmic index depth under its ordinary assumptions. The pricing arithmetic itself uses constant work in the bounded integer domain. The experiment includes stack and transport instructions whose elapsed costs depend on the particular runtime and deployment.

## Exercises

**Exact cents.** Compute tea at quantity three before and after the policy change. Explain how rounding the discount differently would change the observed output.

**Failure classification.** Predict an unknown item response before and after the upstream process stops. Compare it with the result for a known item.

**Paired estimation.** Explain why measuring all modular blocks first would make a host load change harder to distinguish from mode. Identify the raw field that preserves pair membership.

**Effort.** Verify the patch footprint and explain which deployment unit each architecture requires for the new pricing policy.

## Solutions

**Exact cents.** The first charge is 338 and the second is 375. Rounding the discount to 38 would yield 337 in the first case. The fixture and `threshold_witness` capture the distinction.

**Failure classification.** The handler returns 404 for unknown items in both conditions. A known item returns 200 while the worker is reachable and 503 after it stops. The process-stop scenario executes all three relevant assertions and `available_equivalent` and `unavailable_fails` explain the modeled branches.

**Paired estimation.** Alternating order reduces the ability of a monotone load drift to line up with one mode. The CSV pair field holds the grouping. The summary records the minimum and maximum block p95 values alongside the pooled percentile.

**Effort.** Inspect `evidence/threshold.patch`. Each alternative changes one condition in its own pricing implementation. The modular change rebuilds Java. The split change rebuilds Go, and the retained Java front end still satisfies the public protocol. The executable change experiment checks both resulting configurations.

# Research question

Does the measured boundary effect persist when the two policies are implemented on the same runtime and when requests arrive concurrently? Preserve the exact SQL, mix and externally observed values. Add a same-language split control and randomized blocks over two concurrency levels. If a boundary gap vanishes in the same-language comparison, the original treatment does not isolate a transport mechanism. Archive CPU load, classifier outcomes and run order so readers can distinguish those explanations.
