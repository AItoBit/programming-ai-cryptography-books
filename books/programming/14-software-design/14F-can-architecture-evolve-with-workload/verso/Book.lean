import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can Architecture Evolve With Workload?" =>
%%%
authors := ["AItoBit"]
%%%

# A graph that changes after deployment

Two components exchange most requests at the start of the day. You place them together. Later the hot path shifts to a different pair. Moving a component could reduce network traffic, but a move has its own cost. This book derives and executes a small placement rule. It compares a static baseline and an adaptive policy on the same trace, then applies both placement sequences on a local two-node Kubernetes cluster. You need weighted graphs, a basic understanding of Pods and enough Python to inspect a CSV file.

Four named components fit on two nodes with capacity two per node. A trace row contains epoch, source, destination and event count. The cost model assigns one delay unit to a request within a node and nine to a request across nodes. It charges 300 additional cost units whenever a component changes its node. Cost units are assumptions of the replay model. They let us ask when a displacement pays for itself without claiming an application-level timing equivalence.

# Solve the smallest meaningful case by hand

The baseline pairs a with b and c with d, matching initial high traffic. In the burst epoch, the hot pairs become a with c and b with d. Keeping the old placement sends 162 requests across the node boundary. Grouping by the new pairs sends 14. The reduction saves 148 times eight units, or 1,184. Two components move and their movement penalty is 600. The new placement is favored by the defined additive objective.

In the following epoch, the old groups regain a narrow advantage in cross-node traffic. Switching back would save eight crossings, worth 64 units. The 600-unit move costs more. The policy therefore holds its placement, even though its transient communication term exceeds the static baseline. This small case explains a useful distinction between reacting to changed traffic and chasing every fluctuation.

The decision considers all placements that satisfy capacity. For four components there are six ways to choose the pair on one labelled node. Evaluate each against the incumbent using the same trace. The tie-breaking order prefers fewer moves, followed by a deterministic node assignment. Keeping the incumbent is feasible, so the chosen score cannot be greater than the no-change score for that epoch. This is a one-epoch guarantee. An algorithm with knowledge of future traffic could prefer a different multi-epoch sequence.

# Prove the small parts and expose the assumptions

`no_worse_than_first` proves a generic scan lemma. At each step the candidate is retained only if its score improves on the incumbent. Induct on the remaining list. If the candidate improves, the remaining scan is bounded above by the candidate and transitivity gives the original bound. If it does not improve, apply the same hypothesis to the unchanged incumbent. The Python lab similarly evaluates all feasible placements, and the test checks the score bound at every epoch.

`burst_crossings`, `two_changes`, `burst_pays` and `brief_stays` check the explicit arithmetic. They depend on the listed trace, one and nine delay units, and the penalty per move. `ready_capacity` checks one slot count in the finite model. These are placement and cost properties. Kubernetes scheduler behavior, rollout readiness and actual network latency require separate evidence.

For C components and N nodes the simple enumeration considers up to N to the C assignments before filtering. Each candidate evaluates the trace edge list and a component-level movement count. This is suitable for the teaching graph. A production scheduler might use heuristics, min-cut relaxation or mixed integer optimization, and the resulting objective bound would need a different proof. If a trace omits forced affinity or does not reflect application behavior, a mathematically optimal score may still yield a poor production decision.

# Exercise the Kubernetes boundary independently

The Python replay generates Kubernetes Deployment manifests for the static and adaptive sequences. Each stateless placement probe uses an exact hostname selector. The lab creates a two-node kind cluster with a pinned Kubernetes node image. It applies the manifests, waits for Deployment readiness and reads the actual Pod node names and identities back from the API. A change is accepted only if the observed node matches the target and a moved component has a different Pod identity.

This Kubernetes experiment confirms placement and recreation for these placeholder Pods. Its apply-and-readiness timing records an operational step on the same host. The traffic volumes, communication-delay estimates and movement charges are projections from the graph, not application measurements on the Pods. A pause container sends no equivalent application traffic. In particular, a Pod recreation is not a test of state transfer, interrupted client requests or lost in-flight work.

The archived schema records the namespace, epoch, component, observed node, Pod identity and measured rollout duration. Multiple component rows share one rollout observation. Use that grouping when analyzing uncertainty. One rollout per policy and epoch is descriptive evidence. It cannot estimate a distribution over machine classes or externally managed clusters.

# Reproduce and review

Run `bash code/check.sh` with Docker, kind and kubectl. The script computes the projections first, tests invalid trace and capacity errors, then creates a disposable cluster using a private kubeconfig. The same trace drives both policies. The evidence directory holds projected per-epoch totals and read-back Kubernetes rows. A failure to schedule or reach readiness stops verification. Inspect the node and cluster logs before drawing a timing conclusion.

## Exercises

**Count.** Compute the crossing count for the static placement during the burst and predict the count after the adaptive move.

**Break even.** Determine whether both moves pay for themselves at a penalty of 300 units per change. Repeat the argument for the brief reversal.

**Capacity.** Set the capacity to one per node for four components. Predict what the search reports and explain why returning a partial assignment would violate the model.

**Interpret.** Identify a measurement that the Kubernetes replay provides and a latency conclusion that needs a different workload.

## Solutions

**Count.** The crossing totals are 162 and 14. The paired projection rows and `burst_crossings` check the values.

**Break even.** The burst saves 1,184 communication units and pays 600. During the brief reversal the projected savings are only 64, so the adaptive policy holds. The code tests both choices. See `burst_pays`, `two_changes` and `brief_stays`.

**Capacity.** The two nodes would have two slots in total. The generator rejects that infeasible input before selecting any plan. The real fixture and `ready_capacity` check the successful two-slot placement on each node.

**Interpret.** The replay measures submission-to-readiness time and confirms the actual Pod nodes. An application p95 latency comparison would require driving the same application traffic through both live topologies. The projected tails are derived from two fixed latency inputs and are labelled separately.

# Research question

At what migration penalty does an adaptive policy become less useful than the static baseline for bursts of varying duration? Sweep penalty and burst length on preregistered traces. Use a repeated runner for identical Kubernetes placements and a separate application load generator if measuring latency. A model whose chosen transitions consistently lose under measured communication and rollout costs would be refuted for that operational envelope. Keep counterexamples where the static partition wins and record the cost assumptions that produced each choice.
