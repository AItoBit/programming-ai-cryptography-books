import VersoManual

open Verso.Genre Manual

#doc (Manual) "Actor Systems Across Runtimes" =>
%%%
authors := ["AItoBit"]
%%%

02P · Build the same retrying job router in Erlang, Elixir and Go. Force a worker to exit on both sides of an effect, and compare recoveries without confusing a retry with a duplicate application.

# A missing acknowledgment has two explanations

Your router sends a job that adds one entry to a sink. The worker exits and the acknowledgment never comes. The exit tells the router it cannot wait for that worker. It does not tell the router whether the sink already made the change. Retrying is necessary in one scenario and causes a duplicate in the other unless the sink recognizes the logical job.

This project runs local workers and a router with a surviving in-memory sink. The fault injection is deterministic. The worker either exits before offering an effect or receives confirmation of the effect and exits before acknowledging the job. The router retries once after observing the exit. You need basic message passing, familiar integer counters and one of the three listed languages. Each runtime uses its standard tools and requires no third-party packages.

# Chapter 1 · Specify one protocol and three failure positions

An attempt starts a worker for the same logical job key. Before offering the effect, the worker can exit deliberately. Otherwise it sends an effect proposal and waits for the sink confirmation. Only after confirmation can it send a job acknowledgment. An injected exit at that point leaves a completed effect and no job acknowledgment. In the normal case the worker sends the acknowledgment and exits. The router observes that exit too, but retries only when the acknowledgment is missing.

The sink tracks three quantities: offers, applied effects and suppressed offers. An ordinary sink applies every offer. A deduplicating sink applies only the first and confirms later offers without applying them again. Both policies let a healthy retry acknowledge its completed job. Each test starts with an empty sink and uses one logical job. Within that contract, nonzero applied count identifies that the key has been seen. A real multi-key system would need a durable mapping, retention policy, and coupling between the deduplication record and effect.

The timing interval begins after the router receives the first exit notification and determines that retry is required. It ends when the retry has acknowledged and the router has observed its exit. The measurement includes local worker startup and scheduling inside the interval. It excludes initial failure detection and any durable recovery. A no-retry control has no recovery duration.

## Lab 1 · Predict a retry without duplicates

The worker exits before the effect. What changes if the sink is deduplicating? Count attempts, offers and applications.

Solution. In either policy the first attempt contributes no offer. The healthy retry makes one offer, which the empty sink applies. The trial therefore makes two attempts, one offer and one application. No offer is suppressed. Every executable tests both variants of this condition. Lean's [`beforeExit`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02P-actor-systems-across-runtimes/lean/Router.lean#L33) verifies the exact predicted counters for arbitrary choice of the policy flag.

# Chapter 2 · Observe exit explicitly

In Erlang the router creates each worker with a monitor. Its receive loop matches the worker identifier and the unique monitor reference. It handles an effect proposal and confirms it, observes a job acknowledgment when it occurs, and observes the DOWN notification when the worker terminates. Elixir expresses the same pattern through its own receive syntax and monitor wrapper. Both run on the BEAM virtual machine. The language comparison gives two implementations of the same monitored protocol, rather than two independent virtual machines.

Go uses unbuffered effect, confirmation and acknowledgment channels plus a separate exit notification. A deferred function reports the worker's exit reason. An unbuffered channel prevents the sender from completing the acknowledgment send without the router receiving it. The Go program models explicit local supervision around a goroutine, with no claim that it provides a BEAM monitor. In all three implementations, the injected after-commit failure can occur only after the sink has replied. This handshake fixes the crucial order without hoping for a scheduling race.

Each scenario has constant logical message and state cost per attempt, and each configured replay makes at most two attempts. Executing R repetitions over C scenarios costs O(R times C) attempts and produces the same order of measurements on output. The recorded system uses immediate retry without backoff because the fault is injected on the first attempt only. Production retry budgets and timeouts depend separately on workload and failure assumptions.

## Lab 2 · Distinguish acknowledgment from application

Trace a worker that exits after confirmation with the ordinary sink, then rerun with the deduplicating sink. Does the router issue fewer offers in the second trial?

Solution. The first worker offers an effect which the sink applies. Both routers retry because both lack the job acknowledgment. The plain sink applies the retry again, so there are two offers and two effects. The deduplicating sink confirms the second offer without reapplying it, so there are two offers and one effect. It has suppressed one. [`afterExitDuplicates`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02P-actor-systems-across-runtimes/lean/Router.lean#L35) and [`afterExitDeduplicates`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02P-actor-systems-across-runtimes/lean/Router.lean#L37) prove these statements for the protocol model. The Erlang, Elixir and Go traces match these exact counts.

# Chapter 3 · Prove what the state model actually promises

The abstract sink is a record of offers, applied effects and suppressed offers. Its transition for a new proposal tests whether this is a deduplicating sink with an existing application. If so, it increments offers and suppressed while preserving applied. Otherwise it increments offers and applied. A clean attempt supplies a proposal and returns acknowledgment, a before-exit attempt supplies neither, and an after-exit attempt supplies the proposal without acknowledgment.

For deduplication, prove a one-step invariant: from a state with at most one application, another proposal still leaves at most one application. If no application exists, the new count is one. If an application already exists, the count is unchanged. Induction over a list of offers proves the property for arbitrary repeat length. The library's [`dedupPreservesBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02P-actor-systems-across-runtimes/lean/Router.lean#L39) and [`repeatedOffersAtMostOnce`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02P-actor-systems-across-runtimes/lean/Router.lean#L44) give the stated hypotheses. The check for these programs avoids a second application while the original sink is intact.

There is no theorem here that makes an independent external service exactly once. If a real sink loses its deduplication state or can crash between recording the key and creating the effect, the hypotheses no longer fit. A persistent idempotency key, a transaction or a reconciliation protocol would have a different fault model. Treat worker restart, router restart and sink failure as separate events when extending the system.

## Lab 3 · Read the scope of an invariant

Suppose the router retries a job five more times with the same surviving deduplicating sink. Can the number of applied effects exceed one? What if the sink restarts and forgets the key?

Solution. It cannot exceed one in the first scenario because the invariant composes for every offer. In the second, the new sink starts without evidence of prior work. A second application is possible even with the same nominal policy. The executable replay tests the one-retry case and the Lean theorem covers arbitrary repetitions under the surviving-sink hypothesis. The normal control also verifies that a successful acknowledged attempt needs only one launch.

# Chapter 4 · Compare measurements with their boundary

The experiment uses five scenarios with 25 repetitions per implementation. All 375 observed trials matched the predeclared semantic table and there are 300 actual retry durations. Raw traces and the summary preserve the scope and positive duration for each retry. An unknown fixture label was rejected by each executable. There are three execution paths, but Erlang and Elixir use the same BEAM version. Go's exit notification is implemented differently, so runtime timing comparisons include differences in the observation mechanism.

For the after-commit case with deduplication, the recorded medians were 1,943 ns in Erlang, 2,514 ns in Elixir and 1,412 ns in Go. The ranges were 1,793 to 3,915, 2,373 to 4,297, and 1,312 to 10,756 ns respectively. These are local process samples on the recorded host. They include neither remote requests nor first-attempt detection. The repetitions share each language process, and the maxima are observed extrema in a small sample, not tail quantiles or service guarantees.

A refutable claim for a new experiment is that a small change in monitoring strategy affects time only and not logical outcomes. Fix the worker protocol and paired fault cases, keep the effect and acknowledgment counts, and compare the first diverging trace if any. Then measure multiple independent process starts and add a real service boundary if the question concerns remote latency. Do not infer durability from these in-memory experiments.

## Lab 4 · Diagnose a misleading number

One implementation reports two attempts and zero duplicate applications. Can you tell whether it used deduplication? Which recorded fields would let you distinguish the explanations?

Solution. No. An exit before offer gives two attempts and one application with either sink policy. An exit after application also gives zero duplicates when the second offer is suppressed. Check the number of offers, number suppressed and recorded fault location. For before-exit those numbers are one and zero, and for after-exit with deduplication they are two and one. The independent checker validates these fields on every row before summarizing timing.

# Reproduce the edition

Use the README to build all three sources and run the shared fixtures. The Lean and Verso builds are independent. The executable comparison verifies the specified cases, while the proof concerns the abstract sink. Each evidence record identifies the version, the scope of the sample and the command that produced it.

# Primary references

[Erlang/OTP 27 monitor documentation](https://www.erlang.org/docs/27/apps/erts/erlang.html#spawn_monitor/1) describes monitored processes. [Elixir Process](https://hexdocs.pm/elixir/Process.html#monitor/1) documents the corresponding interface. [Go memory model](https://go.dev/ref/mem) specifies channel synchronization. [Go 1.24 release notes](https://go.dev/doc/go1.24) describe the recorded toolchain family. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) describes the proof language.
