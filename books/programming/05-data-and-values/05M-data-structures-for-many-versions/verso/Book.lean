import VersoManual
open Verso.Genre Manual
#doc (Manual) "Data Structures for Many Versions" =>
%%%
authors := ["AItoBit"]
%%%

05M · Implement a persistent vector with undo in Clojure and Scala. Recheck historical snapshots after each operation and count how many explicit nodes an update replaces.

# An edit should have an address and a history

Suppose a user corrects a line in a notebook, reads the result, and then presses undo. If the program kept only a mutable array, undo needs either a recorded inverse mutation or an independent old copy. An immutable tree can preserve the entire old root. It copies the path required to edit that line and shares the unaffected parts. Restoring a version becomes a decision about which root is current.

We will implement a 64-slot vector over integer values, with append, point replacement, indexed read and undo. The sequence of live entries is a prefix of the capacity, so append always writes at the old logical size. Replacing an existing value never changes that size. Each vector value comprises a root and its size. An independent history of observed snapshots allows the test harness to look at abandoned branches after an undo followed by another edit. Prerequisites are indexing, immutable values, and recursion over a tree. No garbage collector or compiler optimization is needed to explain the sharing property.

# Chapter 1 · Turn an index into a path

Use a four-way tree with three branch levels and a leaf. Each slot from zero through 63 uses three radix-four digits. The leading digit selects a block of 16 slots. The next narrows it to a block of four, and the final digit selects one leaf. In binary these digits are successive two-bit groups. The two implementations share the same extraction rule. The absence of a child means that the corresponding group has no materialized nodes yet. An explicit zero stored in a leaf is still a present value.

A read first checks the logical size. Accessing a missing leaf after passing the bounds check would break the invariant that every slot in the logical prefix is present. The audit compares every current and archived vector with an independent tuple-based model after each operation, so this inconsistency would be visible even if insertion and lookup accidentally shared the same wrong address in a few isolated cases.

## Lab 1 · Route two adjacent addresses

Write the radix-four digits of indices 15 and 16 and decide which nodes a lookup shares. What should a read at index 16 do when the logical size is 16?

Solution. The digits are zero, three, three and one, zero, zero. The root is common, but the access paths separate at its first child. With logical size 16 the second index is just outside the vector and the program reports bounds. The operation corpus crosses the boundary by appending through it. Lean's [`putSame`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05M-data-structures-for-many-versions/lean/Persistence.lean#L26) establishes the mathematical same-path result, and [`putOther`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05M-data-structures-for-many-versions/lean/Persistence.lean#L32) establishes that a different equal-length path retains its old value after an update.

# Chapter 2 · Rebuild exactly the affected branch

Write recursively down the selected path. At the bottom create a new leaf holding the requested value. When returning, create a new branch at each visited level. Its selected child is the new child and all other child references still point to the originals. Never mutate a node. A write through an absent node behaves as a write into an all-absent group.

Clojure stores explicit branches as immutable maps holding vectors of four children. Scala stores them as tagged Branch or Leaf objects, with a Vector of four optional children. Both represent a complete vector by a shallow wrapper, a root reference and the size. The programs contain an identity check for a sibling outside a changed top-level branch. It must be the exact same object in old and new versions. The check is stronger than equality of its contents.

The Lean model uses a binary tree and a list of bits. At a branch's first step the two paths either diverge, in which case their unaffected child is reused, or agree, in which case the induction hypothesis applies to shorter paths. This proves [`putOther`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05M-data-structures-for-many-versions/lean/Persistence.lean#L32) with the same-length hypothesis. It deliberately excludes ancestor and descendant confusion in a variable-length encoding. The concrete four-way layout groups pairs of bits and is exercised independently. The proof treats structural trees as values and does not predict a JVM object's size or the point at which runtime reclamation occurs.

## Lab 2 · Count newly created and replaced nodes

Start from an empty vector and append the first and second items. Count the explicit branch and leaf nodes created in each operation, and distinguish an allocation into an absent slot from copying an occupied node.

Solution. The first append creates four nodes from previously missing positions. The second follows the same three branch nodes as the first append but reaches a different leaf. It replaces three occupied branches and creates one fresh leaf. Once the first 16 slots are present, appending slot 16 replaces the root and creates the three lower path nodes in an unused top-level branch. The oracle computes path occupancy by testing whether the start of each containing interval precedes the old length. The recorded cost rows cover the first slots and the transition into a different root child. Lean's [`copyBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05M-data-structures-for-many-versions/lean/Persistence.lean#L53) proves that at most one old node for each position on a modeled path is replaced.

## Lab 3 · Edit a shared vector and prove non-interference

Start with a full vector and replace slot zero. Predict the count of occupied nodes replaced and describe the observation that would catch a change to slot 17.

Solution. The three branches on the path and the occupied leaf are replaced, giving four copied nodes and no allocations at previously absent positions. A direct test compares all values in both snapshots. The object identity assertion also checks that a branch containing other positions is still shared. The proof [`editExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05M-data-structures-for-many-versions/lean/Persistence.lean#L85) computes one modeled replacement and shows that the prior root still yields the earlier value. The generic equal-length theorem [`putOther`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05M-data-structures-for-many-versions/lean/Persistence.lean#L32) determines what happens at a distinct slot.

# Chapter 3 · Undo by selecting an older root

Maintain a stack whose last entry is the current snapshot. A successful edit pushes a new snapshot. Undo removes the top root and reinstates the previous one. Reading, reaching the capacity bound or attempting an invalid replacement leaves the stack unchanged. Undo at the initial snapshot reports empty history. A later edit after undo starts from the actual current root and can start a different branch. The test harness archives every successful old result even when the interactive history has dropped it. This makes sharing bugs more likely to surface.

The theorem [`undoSaved`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05M-data-structures-for-many-versions/lean/Persistence.lean#L76) follows by reducing the history operations. Saving creates a list with the new root followed by the old one, and undo removes only the new root. A proof that uses this procedure does not require calculating an inverse replacement or remembering the overwritten integer in an external log. [`historyExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05M-data-structures-for-many-versions/lean/Persistence.lean#L89) runs the model's small success case and the rejection at the initial element.

## Lab 4 · Branch after undo

Append 6, append 8, undo, then append 9. Name the current vector and explain how to check the discarded vector without adding redo to the public interface.

Solution. The current vector contains 6 then 9. The discarded root still yields 6 then 8 when retained independently. The audit archive keeps it and rechecks it after every subsequent operation, including malformed indices and capacity failures. Both implementations validate a full-capacity undo and a different replacement branch. The model's [`undoSaved`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05M-data-structures-for-many-versions/lean/Persistence.lean#L76) theorem proves restoration of the old root. Neither the model nor the application consumes or mutates that root.

# Chapter 4 · Read the counts as a cost model

Every successful edit constructs four explicit nodes at capacity 64. A depth h tree with fixed branching factor uses O(h) navigation work and O(h) new tree nodes per successful write. Building a branch also copies its fixed-size array of child references. If the tree can grow, h scales logarithmically with capacity. Undo introduces no explicit tree node. The snapshot wrappers, history vectors, archive storage and runtime allocations of ancillary collections are excluded from these counts. Revalidation of every snapshot uses time proportional to the sum of their logical lengths, and the book makes no asymptotic claim about this deliberately expensive test harness.

The 190-step corpus includes deterministic edits, boundary queries and seeded operations. Both runtimes matched the independent snapshot stream, and each matched 12,546 archived snapshot appearances. There were 105 successful mutations with 319 occupied nodes copied and 101 explicit nodes allocated at missing positions. Those totals sum to 420 explicit node constructions. They describe the observed trace, including rejected operations and undo that produce no explicit tree allocations. The proof concerns structural update and restoration. JVM allocation bytes, collection internals and pause times were not measured.

A follow-up experiment can compare this fixed layout to a flat-copy baseline and a tail-buffer radix vector under predetermined mixes of appends and random reads. Retain the same value oracle. Separate logical node counts, actual allocation and time spent tracing shared state. A workload that appends mostly within one tail block may refute a claim that each append must copy a full path in all persistent designs. Publish the version sequence, load mix and counts with any timing claim.

# Primary references

[Clojure data structures](https://clojure.org/reference/data_structures) describes persistent immutable vectors used as small collections in the Clojure 1.12.0 implementation. [Scala 2.13.16 immutable Vector](https://www.scala-lang.org/api/2.13.16/scala/collection/immutable/Vector.html) documents the host structure used for history and child arrays. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents recursive definitions and induction.

