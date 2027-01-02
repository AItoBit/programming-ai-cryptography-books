import VersoManual
open Verso.Genre Manual

#doc (Manual) "Correct Incremental Compilation" =>
%%%
authors := ["AItoBit"]
%%%

# Reuse can be a correctness theorem

A compiler has yesterday's result for a source file. That file has not changed, but a dependency has. Can the compiler reuse yesterday's result? It depends on what the dependency produced and what the recorded cache key says about the original computation. This book models these conditions on a finite acyclic graph, proves incremental and fresh results agree, and executes a small OCaml counterexample to ignoring dependency outputs. You need lists, arrays, functions and induction on a list. Simple arithmetic makes every dependency visible.

Each node has a local nonnegative integer and a list of predecessors. Its output is its local value plus the sum of predecessor outputs. Nodes have zero-based indices and every edge goes from a lower index to a higher one. Thus the array order is a topological order. If a predecessor occurs twice in an input list, it contributes twice. The cache key contains the local value and the ordered list of results from exactly those predecessors.

# Build fresh and trace the dependence

Node zero has source two and no dependencies. Node one has source four. Node two has source five and depends on node zero, so it returns seven. Node three has source six and depends on node one, so it returns ten. Node four adds its own one to outputs seven and ten, giving 18. Node five is a separate leaf with source seven. The resulting vector is two, four, seven, ten, 18, seven. These six nodes give both a changed path and an unrelated path.

A fresh build starts with an empty prefix and walks the graph in topological order. All requested predecessors have already finished. Form the current key from its local source and selected outputs from that prefix. Evaluation turns this key into the next output. Append it to the prefix and continue. The longest possible dependency chain is bounded by the number of nodes because every edge increases the index. In Lean, `increasing_path` follows by transitivity along concatenated paths and `no_cycle` rules out a path from an index to itself.

An array makes runtime access of an already built predecessor direct. The OCaml implementation rejects negative arguments and dependency indices outside the earlier prefix. It checks machine-integer addition before performing it. The Lean model uses exact natural numbers and a default for out-of-range lookup. The topological precondition ensures that default is unused on intended graphs. This separation keeps the theorem about cache reuse independent from the parser, while the executable protects its graph contract.

# Compare keys instead of modification times

A cache entry pairs its full key with the output produced for that key. If the new key equals the old key, use the recorded output. If it differs or there is no entry at that position, evaluate the new key. A trusted entry was constructed by applying the same evaluator to its recorded key. The key and result need separate checks if entries are imported from an untrusted source. In the laboratory the previous cache is created in memory by a successful build with the same operator.

Change only node zero's local value from two to three. Its key differs and its result becomes three. Node two sees an input change and returns eight instead of seven. Node four now returns 19. Nodes one, three and five see the same keys. The exact rebuilt set for this example is nodes zero, two and four. A second fresh build obtains the same results without reading the cache. When a source edit leaves a predecessor output unchanged, its dependents may still reuse their results. The key stands for what evaluation reads, which is more precise than a blanket dirty flag.

For a negative control, compare just local values. Node zero still rebuilds. Node two incorrectly reuses seven because its local value is five in both cases. Node four then reuses 18. The compilation finishes even though its result vector differs from a fresh build. This is the failure caused by an incomplete key. The Lean declaration `incomplete_key_counterexample` compares the two keys for node two. Their local values agree and their evaluated results differ.

# Prove equality of the two walks

First prove `choose_sound`. An empty cache gives a fresh result. When there is an entry but its key does not match, the definition evaluates freshly as well. In the remaining branch, the entry's value equals evaluation at its old key by trust. Substitute the equal keys to obtain the expected value. This local result requires no information about descendants or the number of times a key is used.

Now compare two walks over the same graph and starting prefix. The empty graph returns that prefix in both walks. For a nonempty graph, each walk reads the same earlier prefix and constructs the same current key. The local theorem ensures the cache choice equals the fresh value. Append an identical result to each prefix. The tail of a trusted cache is itself trusted, so the induction hypothesis applies to the remaining nodes with that shared updated prefix. The declaration `reuse_agrees` states the equivalence for every finite node list under the stated trust hypothesis.

This argument proves semantic equivalence under the model. A compiler might consult toolchain versions, flags, hidden configuration or a filesystem outside its declared imports. Such inputs have to be tracked by the cache policy or covered by a separate invariance argument. The proof supplies a clear point to audit: which values determine evaluation at a key? The stale-result experiment shows what happens when a dependency output is absent from that answer.

# Account for tracked work

Given an ordered graph and arrays of previous outputs, validation and gathering dependency values take linear work in nodes plus edges. Comparing structural keys can inspect their full dependency lists in the worst case. Recompilation performs evaluation only when a prior key is unavailable or differs. In this toy arithmetic evaluator the work of key comparison can be as large as evaluation, so recomputation counts are the observable quantity. They do not imply a time saving. Lean appends to list prefixes for a straightforward invariant. Those model operations are outside the native array complexity analysis.

Run `bash code/check.sh` to compile OCaml, reproduce both edit paths and save the result vectors. The executable also rejects a self-edge, a forward edge in a cycle, an overflowing sum and a cache of the wrong length. The test checks both that the incremental output equals the fresh one and that exactly the expected nodes re-evaluate. These observations are deterministic outcomes on the supplied graph. The formal theorem addresses the broader class of graphs with a correctly interpreted order and a trusted cache but leaves testing of a native runtime separate.

# Exercises and solutions

**Trace a fresh graph.** Calculate the six original outputs and explain why the independent last node remains seven. In index order the predecessors of node four contribute seven and ten. With its local one this gives 18. The last node has no dependencies. The OCaml initial case checks the full vector and `base_outputs` computes it in Lean.

**Follow a change.** Edit node zero and identify which nodes recompute. The new result three propagates to node two and then four. The other inputs stay identical. Rebuild exactly zero, two and four. The native log reports the rebuilt indices and checks all outputs against a fresh build. Lean declarations `edited_set` and `edit_outputs` check the rebuilt set and resulting vector. `reuse_agrees` gives the equivalence under trusted complete keys.

**Find the missing input.** Use local values as the whole key and locate the first stale result. Node two reuses seven instead of eight because both versions have local value five. The complete key includes the predecessor changing from two to three. The Lean counterexample checks equal local values and unequal outputs. The OCaml negative control records the disagreement in the final vector.

# Ask when a richer key pays

Would caching normalized dependency results reduce recomputation without changing outputs on a realistic build corpus? Prepare a fixture with value changes, source rewrites that preserve an output, and a deliberately omitted configuration input. Compare the complete-key policy with a source-only policy and run each against a fresh build. One fresh discrepancy refutes equivalence for that policy on the chosen corpus. Measure how much work both key calculation and evaluating nodes require before attributing latency changes. The present prototype isolates the equivalence question and one failure mechanism.

Mokhov, Mitchell and Peyton Jones's [Build Systems à la Carte](https://www.microsoft.com/en-us/research/wp-content/uploads/2018/03/build-systems-5ab0f42d0f937.pdf) describes a broader range of build-system designs. The [OCaml Array API](https://ocaml.org/manual/4.14/api/Array.html) documents the indexed storage used by the executable. Both the native log and the kernel audit are archived beside this edition.
