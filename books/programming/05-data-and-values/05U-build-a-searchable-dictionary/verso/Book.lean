import VersoManual
open Verso.Genre Manual
#doc (Manual) "Build a Searchable Dictionary" =>
%%%
authors := ["AItoBit"]
%%%

05U · Implement and compare a sorted array, a trie and a hash table. Same words, same queries and a common definition of prefix results.

# Give the client two kinds of queries

An editor often needs to ask whether a complete word exists. A completion engine needs every word that begins with an unfinished prefix. An index that quickly answers the first question may have to inspect every entry for the second. Before comparing representations, specify the result so that an implementation cannot claim to be faster by omitting a word or changing its output order.

Our dictionary is a set of nonempty lowercase ASCII words of at most 32 letters. Input duplicates do not change membership. A query for the empty word is always false. The empty prefix matches all words, in ascending byte order. A prefix with no match returns an empty list. Python and C++ implement each of the three representations and test against a simple set-and-prefix oracle. A generated workload exercises common initial strings and distinguishes hits from misses. Familiarity with arrays, loops and basic recursion is enough to start.

# Chapter 1 · Store words in a sorted array

Make a sorted array by deduplicating the dictionary and placing words in ascending order. Binary search locates the first element not less than the query. If the array ends there, the query is absent. If the first candidate is unequal, every later entry is at least as large and no earlier entry can match. Checking the exact first candidate gives membership.

A prefix gives a contiguous range because lexicographic order first compares the characters in the prefix. A word that diverges earlier than the end of the prefix lies either before the whole block or after it. A word shorter than the prefix can fall before the first match, but not between two matches. Python uses two lower bounds, the first for the prefix and the second for the prefix followed by the character after z. This upper sentinel is legal in the comparison, outside the stored alphabet, and greater than every word continuing the prefix. C++ finds the first candidate and then steps forward while the prefix still matches. Both generate the same half-open run of matching words.

The Lean theorem [`windowPartition`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05U-build-a-searchable-dictionary/lean/Dictionary.lean#L65) proves the index partition for a half-open interval. Its inputs are the chosen lower and upper indices. It does not establish that the host column's computed endpoints are correct for an arbitrary comparator. The contiguity argument above uses ASCII word semantics, and the executable tests check exact ordered outputs on the supplied inputs.

## Lab 1 · Find the right edge of a prefix block

Take cab, car, carbon, cart and dog in sorted order. Mark the interval for car. Does the word car itself appear? Give the result for ca and for the empty prefix.

Solution. Car, carbon and cart occupy zero-based indices one through three, so the interval starts at one and excludes four. The word equal to the prefix is included. Prefix ca additionally includes cab, and the empty prefix includes all five entries. The fixture repeats car in the unsorted input deliberately. The replay checks that this adds no result. Lean's [`rangeExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05U-build-a-searchable-dictionary/lean/Dictionary.lean#L76) computes a comparable numerical half-open interval boundary.

# Chapter 2 · Distinguish a path from a word

A trie stores one edge for each successive character. A shared prefix uses a shared path. Each node has a separate terminal marker, because the path for a word can exist without the word itself. For example, entering cart creates a path spelled car. Until car itself is inserted, that prefix may have a completion but no exact hit.

The C++ trie holds a 26-entry child table at every node and stores nodes in a vector indexed by integers. Zero in a child entry means absent. The root is at index zero and is never a child. The Python implementation stores a sparse dictionary of actual children and reserves the empty key as the terminal marker. It traverses those children in sorted order for completion. In both implementations, a completion starts by following the prefix's path. After reaching its node, visit that subtree and emit the prefix if its own terminal marker is set. The serialized outputs include the complete word spellings, not only their count.

The independent Lean model gives a trie two children using bits as the alphabet. [`lookupInsert`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05U-build-a-searchable-dictionary/lean/Dictionary.lean#L24) proves that searching after an insertion succeeds exactly when the query equals the inserted word or the previous tree already contained it. Induction compares the first edges. If they differ, the untouched branch retains the old answer. If they match, the induction hypothesis applies to the two suffixes. [`lookupModel`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05U-build-a-searchable-dictionary/lean/Dictionary.lean#L45) lifts this result to a list and thereby covers repeated insertions. [`prefixSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05U-build-a-searchable-dictionary/lean/Dictionary.lean#L58) proves that looking up a suffix from the prefix node agrees with looking up the concatenated word at the root. The model does not prove a refinement for C++ vector allocation or Python dictionaries.

## Lab 2 · Separate an exact lookup from a completion lookup

Insert car and cart. Query ca as an exact word and as a prefix. Then ask for completions of cart and z. Explain which node needs a terminal marker.

Solution. Ca is absent as a word but returns car and cart as completions. Cart is a terminal leaf, so its prefix result contains cart. Z has no path and gives no results. The runtime harness checks the exact expected results in both languages. [`terminalExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05U-build-a-searchable-dictionary/lean/Dictionary.lean#L71) and [`prefixExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05U-build-a-searchable-dictionary/lean/Dictionary.lean#L72) prove the matching distinction between terminal nodes and traversable prefixes on the binary example.

# Chapter 3 · Use hashing where equality is the question

The hash variants use the host set implementations. For membership, compute the hash and inspect the candidate bucket or probe path, then compare for equality. A collision is not a membership hit. The project relies on the standard containers for this equality check. Hashing does not organize words by their prefix. To satisfy the same interface, these variants scan every word, keep matches and sort them before returning the result.

With N words and at most L letters per query, a sorted membership search uses O(log N) comparisons and a comparison can inspect O(L) characters. A hash lookup typically does expected constant many bucket or probe checks under the container's distribution assumptions, but still reads the query to hash it and can degrade under collisions. The trie follows a path with one transition per letter and then explores the matching subtree. Enumeration also pays for copying the result strings. For the hash prefix procedure, a full scan means at least N prefix checks even if zero words match. A sorted array limits work to its bounds and the matching region.

## Lab 3 · Choose an index after changing the workload

Construct a list of miss queries sharing no prefix with any word. Then construct many empty-prefix queries. Which phases of the three implementations still do appreciable work in these two cases?

Solution. A missing prefix costs the trie a short failed descent and the sorted index a binary search, while the hash variant still scans. The supplied workload includes missing prefix queries and one empty prefix. An empty prefix emits every entry in every representation. The hash variant also sorts. The trie may walk many nonterminal nodes before emitting all words, and the sorted implementation can enumerate from its existing ordering. The tests check the empty and missing outputs and [`prefixSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05U-build-a-searchable-dictionary/lean/Dictionary.lean#L58) gives the formal lookup property on the trie model.

# Chapter 4 · Measure two costs without conflating them

The generated corpus has 4,096 distinct ASCII words formed from eight fixed stems and a deterministic suffix space. The membership workload sends 3,200 queries split evenly between hits and misses. The prefix mix has sixteen queries including the empty prefix. All three indexes in both languages match the complete independent oracle, and each timed pass records 1,600 hits and 9,754 completions. An extra tiny corpus checks duplicate handling, and an empty corpus checks the boundary. Malformed words include uppercase, whitespace and a word longer than 32 characters.

Use seven repetitions per implementation after its construction. Membership time covers the complete stream, with no I/O during the timed section. Completion time includes materializing the full lists and sorting where needed. The saved CSV contains raw nanosecond durations per pass. The timings are observations for this stem-heavy workload on a shared CPU environment, and repetition within one process gives neither independent machines nor a model of a production workload. The median comparison on this run distinguished the lookup winner from the prefix winner. The array gave the lowest median prefix time in both languages. The fastest exact lookups in this sample came from the Python hash table and the C++ trie.

The memory counters answer different questions. CPython traces retained allocations while building the index after the source words are loaded, and the sorted list and hash set can share string objects with that source. The C++ memory resource counts live bytes requested by the index containers, including storage reserved by the container and any allocations made through that resource. It excludes the external corpus, the index wrapper and allocator bookkeeping. For example, the dense C++ trie requested 884,736 live bytes and the sorted index requested 163,840 bytes. This is a comparison within one counting method. An across-language comparison would need a shared resident-memory protocol and a clear account of input ownership and allocator arenas.

## Lab 4 · Refute a universal performance claim

Hypothesize that the trie always wins prefix lookups because traversal starts at the matching node. Which reported case can refute that general statement, and what follow-up workload would distinguish enumeration overhead from the cost of reaching the node?

Solution. The sorted array has the lowest prefix median for the recorded mixed prefix workload, where many results must be materialized. To isolate access, stratify by exact number of returned words and compare missing, singleton and broad queries within the same domain. Keep identical returned results. Report separate raw timing distributions and memory counters. Sorting an empty result or walking a dense array of child pointers may change overhead even when both produce the same observable result. The model proofs establish the relevant membership and path facts, without predicting timing.

# Primary references

[Python 3.12 bisect](https://docs.python.org/3.12/library/bisect.html) specifies lower-bound behavior. [Python 3.12 tracemalloc](https://docs.python.org/3.12/library/tracemalloc.html) explains how traced allocation sizes differ from physical memory. [WG21 C++ working draft, unordered associative containers](https://eel.is/c++draft/unord.req) specifies hash containers and their requirements. [WG21 C++ working draft, memory resources](https://eel.is/c++draft/mem.res) describes the allocation interface. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the recursive model and inductive reasoning.

