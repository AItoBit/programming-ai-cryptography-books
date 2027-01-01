import VersoManual

open Verso.Genre Manual

#doc (Manual) "Can Logic Programs Plan Neural Workflows?" =>
%%%
authors := ["AItoBit"]
%%%

02F · Translate tensor dependencies and lifetimes into constraints. Compare a complete Prolog search with a greedy scheduler on a held-out set of synthetic workflow graphs.

# A valid topological order can still exhaust memory

Two independent model stages both produce tensors. The next stage only needs the tensor from the first one. A topological sorter may run both producers before either consumer, since no precedence rule says otherwise. The plan is legal as an ordering. It can still run out of memory because it keeps both tensors alive while allocating the consumer's output.

You will implement a serial resource planner in Prolog and Python. A complete search answers whether a schedule exists and lists every feasible plan for the small inputs. A greedy method commits to each local decision without revisiting it. The comparison keeps the capacity rule constant and asks what completeness costs in search time. You should be able to read a directed graph, a Boolean mask and a recursive search tree. No neural model weights, accelerator or service are needed.

# Chapter 1 · Write down the resource account

Each task has a nonnegative index, an output size and a set of required predecessors. Task sizes in the runnable fixtures are positive integer memory units. Dependencies are encoded as bits in the predecessor mask. A legal serial step chooses an unscheduled task whose required predecessors have all completed.

At a prefix of the plan, a completed output remains live exactly when a consumer of that output has not yet been scheduled. Immediately before a new task begins, sum the sizes of all live outputs. Charge the task's entire new output on top of this amount. Only after the step can its input buffers become free. A terminal output, which has no consumers, occupies space while the task writes it and can then be discarded. This last rule models a streaming export rather than a requirement to keep all final tensors resident.

The hard budget bounds the peak occupancy for each step. Test the sum against the budget before modifying the prefix. The specification omits parallel execution, in-place updates, allocator padding and host-device transfer. Those omissions explain why the model can compare scheduling choices without needing a hardware allocator. They also limit how its capacity numbers may be used for a real compiler.

## Lab 1 · Trace the first impossible allocation

There are four tasks, A, B, C and D. Sizes are four, four, one and one. C needs A, and D needs B. At capacity eight, calculate the live storage just before C if the first two tasks were A and B. Then exhibit a legal alternative.

Solution. Both producers remain live because neither has had its consumer. Allocating C needs nine units. D also needs nine. The order A, C, B, D instead reaches a peak of five. After C consumes A and its terminal output is discarded, no tensor remains live before B. Both programs implement this exact graph as diagnostic zero. Lean's [`capacityGuard`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02F-can-logic-programs-plan-neural-workflows/lean/Planner.lean#L66) ties choice membership to the budget and [`witnessFits`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02F-can-logic-programs-plan-neural-workflows/lean/Planner.lean#L111) verifies the four-step certificate.

# Chapter 2 · Compile the constraints into choices

Prolog enumerates possible next vertices in numeric order. A goal rejects any vertex already chosen, checks that each input is available, and checks that live storage plus output fits the budget. The plan relation extends the prefix with that choice and recurses. Failure naturally backtracks to another choice. The explicit base case accepts a prefix only when every task has been chosen.

Python has a generator that enumerates the same children. It makes no Prolog calls. To evaluate the live set it scans unfinished consumers and retains any completed tensor with at least one such use. The independent oracle enumerates permutations and simulates them with sets of vertices. Its purpose is to validate exact solution contents without sharing the planner's search structure.

Why is search complete? Suppose a certificate lists a legal schedule. Its first task must be in the candidate list by the definition of legal next task. The rest of the certificate is legal from the updated prefix, so the induction hypothesis places the suffix in the recursive search result. Conversely, each generated schedule has a valid first choice and a suffix delivered by the same rule. At zero fuel the only possible suffix is empty, and it is returned exactly when the prefix is complete. This is [`exactSearch`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02F-can-logic-programs-plan-neural-workflows/lean/Planner.lean#L38) for the finite model.

The cost of forming each set of candidates includes scans of tasks and liveness. In the worst case with all tasks independently ready and no pruning, there can be n factorial complete schedules plus internal prefixes. Output storage can be factorial when all schedules are requested. Greedy avoids the combinatorial branch expansion by picking one feasible child at each level and never backtracking. That saves search but gives up the ability to prove that a dead end implies infeasibility.

## Lab 2 · Observe a heuristic improve under a tighter cap

Apply the smallest-fitting-index policy to diagnostic zero, then to the same graph with capacity five. Why can the tighter cap help that particular policy even though it can never create a new feasible order?

Solution. At cap eight the smallest choice after A is B. It fits immediately but fills all storage, so neither consumer fits next. At cap five, B is temporarily excluded, forcing C. That releases A and the heuristic proceeds through B and D. All legal plans at capacity five are legal at capacity eight, because the constraints relax with capacity. The theorem [`feasibilityMonotone`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02F-can-logic-programs-plan-neural-workflows/lean/Planner.lean#L84) proves this for every certificate in the model. The heuristic explores different prefixes when a candidate becomes newly affordable. Both implementations execute these fixtures. [`greedyCanMiss`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02F-can-logic-programs-plan-neural-workflows/lean/Planner.lean#L112) and [`lowerCapGuides`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02F-can-logic-programs-plan-neural-workflows/lean/Planner.lean#L113) check the two outcomes, and [`tooSmall`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02F-can-logic-programs-plan-neural-workflows/lean/Planner.lean#L114) checks the distinct no-solution case at capacity four.

# Chapter 3 · Retain a shared output through its last use

A frequent accounting error frees a tensor after its first consumer. Consider output A used by both B and C. After scheduling B, C is still unfinished, so A must remain live. After both consumers are scheduled, A drops from the live set. The test for future demand is existential. It asks whether any unfinished task still lists that output as an input.

This definition gives a direct invariant for the state model. Every counted completed tensor has a remaining consumer. Every completed tensor required by an unfinished task is counted. The runnable code recomputes the set from the prefix, keeping the invariant visible. A reference-count implementation could reduce repeated scanning. It would need a separate proof that decrementing on each consumption agrees with the future-consumer rule, including duplicate or missing dependencies.

## Lab 3 · Design a negative resource check

Give A size two and two terminal consumers B and C of size one each. Trace the transition after B. Then explain why detecting a dependency cycle by returning zero plans is different from refusing to parse a dependency outside the graph.

Solution. A remains live at size two after B. The terminal output of B can be released once B has executed. When C runs, peak occupancy is three, after which A and C can be released. Lean's [`sharedInputRemains`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02F-can-logic-programs-plan-neural-workflows/lean/Planner.lean#L115) checks the two prefix footprints, and diagnostic graph six checks the executable output. A cycle is structurally representable but has no legal complete order. A bit naming a nonexistent task violates the input contract. Both programs rejected that invalid term. A graph with no vertices legitimately has one empty plan, which is represented separately from no plan.

# Chapter 4 · Test on graphs the heuristic did not choose

Eight diagnostic graphs isolate boundary behavior. Thirty-six held-out graphs are generated with a fixed seed after the policy has been chosen. The generator first shuffles a topological order and then adds dependencies only from earlier to later vertices. This avoids letting numeric node order always encode the preferred execution path. Output sizes, graph size and capacity vary across the held-out set. The two exact implementations returned the same complete solution sets, also checked against the independent permutation oracle.

Among the 36 held-out graphs, exact search found 12 feasible graphs containing 164 complete plans. The greedy policy found one plan each on ten of those graphs and missed two. The eight diagnostics contributed five feasible graphs and eight complete plans, with one additional greedy miss. A greedy miss is evidence that the chosen run could not complete. The exact oracle is what distinguishes it from a genuinely infeasible graph.

Seven process-CPU samples timed each solver on the same entire corpus. In Python the exact median was about 2.069 ms and the greedy median was about 0.217 ms. The recorded ranges were 1.911 to 2.577 ms and 0.201 to 0.267 ms. In GNU Prolog the medians were 13 and 1 ms, with ranges 12 to 13 and zero to 2 ms. Prolog's timer is quantized at one millisecond. Zero in that data means below timer resolution. Both timing scopes include construction of the result lists, so exact enumeration is doing more output work by design. This is neither a comparison of language implementations in general nor a timing estimate for executing a neural network.

## Lab 4 · Define a fairer search question

Suppose a deployment only needs one legal schedule and does not request all plans. What comparison would separate the choice of search order from the cost of enumerating output?

Solution. Keep the same resource checks and graph corpus, then stop the backtracking solver at its first valid plan. Compare it with greedy on exactly the same success objective and measure candidate expansions as well as process CPU time. A valid plan that greedy misses still refutes a completeness claim about the heuristic. Run the included first mode, which stops backtracking on its first feasible schedule. On every graph it returned exactly the first complete oracle plan when there was one. Its median process CPU time was about 1.446 ms in Python and 12 ms in GNU Prolog. The [`firstSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02F-can-logic-programs-plan-neural-workflows/lean/Planner.lean#L55) theorem proves a checked first result is feasible. This variant isolates the effect of stopping early more closely than enumeration, while the greedy and first solvers still differ in how they explore failed paths.

# Reproduce and extend

The README records the commands, version pins and output grammar. The data directory has the exact plans, every timed sample and the seeded corpus. CPU time measures the planner, not an accelerator. A worthwhile next experiment is to order choices by how much live memory they release. Freeze the ranking rule on diagnostics and compare its feasibility rate on newly generated graph families. Preserve any case where the ranking retains more memory than smallest-index choice. Such a counterexample is more informative than a speed ratio on one fixed graph.

# Primary references

[GNU Prolog 1.5.0 Manual](https://gprolog.univ-paris1.fr/manual/gprolog.html) describes backtracking, term input and runtime accounting. [Python 3.12 graphlib](https://docs.python.org/3.12/library/graphlib.html) provides a topological-ordering comparison without this memory model. [NIST Dictionary of Algorithms and Data Structures, topological sort](https://xlinux.nist.gov/dads/HTML/topologicalSort.html) gives the ordering definition. [OpenXLA, From HLO to Thunks](https://openxla.org/xla/hlo_to_thunks) gives a real compiler setting in which scheduling and buffer allocation are separate concerns. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proof language.
