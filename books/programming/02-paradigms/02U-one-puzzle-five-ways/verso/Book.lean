import VersoManual

open Verso.Genre Manual

#doc (Manual) "One Puzzle, Five Ways" =>
%%%
authors := ["AItoBit"]
%%%

02U · Build five timetable solvers. Give them identical calendars, and compare every answer before you decide what the choice of language changed.

# The same number of answers can hide a disagreement

Two programs return sixteen ways to schedule a workshop. One always starts session A at nine o'clock. The other always starts it one hour later. The counts agree, but the two programs disagree on every timetable. When comparing programming styles, first write a contract strong enough to distinguish changes in implementation from changes in meaning.

This book builds one small, exact problem in Python, Haskell, GNU Prolog, Chez Scheme and JavaScript. The input calendars and output tuples are shared. Each implementation uses an approach that exposes a different part of the problem. Lean supplies a sixth, formally specified reference and proofs of soundness and completeness for its finite enumeration.

You should know lists, simple predicates and one of the five languages. You can read the other implementations by tracing the same four-slot example. The exercises use no package dependencies in any of the primary languages.

# Chapter 1 · Fix the timetable contract

Schedule sessions A, B and C into slot numbers 0 through 3. Each session has a domain of available slots. Two sessions may occupy the same slot unless the calendar says they conflict. A directed precedence rule says that one session must occur strictly before another. Earlier means a smaller slot number. Precedence is neither adjacency nor inclusive ordering.

The file gives one calendar per line, with decimal fields for a numeric case ID, the three domain masks, one conflict mask and one precedence mask. For each domain, the least significant bit represents slot zero, and bit three represents slot three. For example, domain 10 represents slots one and three, because 10 is two plus eight. Bits zero, one and two in the conflict mask represent A-B, A-C and B-C respectively. The precedence bits, from low to high, encode A before B, A before C, B before A, B before C, C before A and C before B.

The output uses fixed session order A, B, C. Each row prints its case number followed by the solution list. The tuples use colons between slots and vertical bars between solutions. Solutions are listed in increasing lexicographic order and there are no duplicates. An empty line of tuples after the comma means no solution. Keep the row for an unsatisfiable case so that a failed or omitted case can be detected. The bit masks and decimal serialization are transport choices shared by the implementations. The mathematical contract is that all slots lie in their declared domains and every applicable rule is true.

```
id  A mask  B mask  C mask  conflict  precedence
2      15      15      15         0           9
expected result: 2,0:1:2|0:1:3|0:2:3|1:2:3
```

Here 9 is one plus eight. It requires A before B and B before C. The answer consists of choosing three distinct slots out of four and then assigning them in increasing order. This example is small enough to solve without a program and precise enough to detect a reversed edge.

## Lab 1 · Write the contract before the loops

For a calendar where every domain is 15 and the conflict mask is seven, find the result count and explain why. Then change the conflict mask to zero and the precedence mask to nine. List the exact answers.

Solution. With all three pair conflicts active, no slot may repeat. There are four choices for A, three remaining choices for B and two for C, yielding 24 schedules. With precedence nine, any three distinct slots can be used in only one order. The four triples are (0,1,2), (0,1,3), (0,2,3) and (1,2,3). Fields one and two in the fixture corpus exercise the all-conflict and chain cases. Each of the five solvers implements both as part of the normal replay. Lean's [`completeChain`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L107) checks the four concrete tuples, and [`exactMembership`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L50) states the general membership contract for the model.

# Chapter 2 · Program one meaning in five ways

In Python, assign sessions from left to right. After choosing a slot for A, remove the inconsistent slots from the remaining domains of B and C. After choosing B, remove incompatible slots from the remaining domain of C. If any such domain becomes empty, abandon that prefix. This is forward checking. The pruning criterion is local: each removed slot already contradicts one specific decision. No new future assignment can change an existing slot comparison.

Haskell describes the product of the three domains with a list comprehension and filters complete assignments by the rules. Read the generators as nested choices. The declarative structure is close to the mathematical set definition, while the list's order provides a predictable serialization.

GNU Prolog describes a solution as a relation. A domain goal instantiates a variable and later goals test the conditions. Since the variables here range over concrete slots, ordinary arithmetic comparisons are sufficient. Backtracking enumerates alternatives without an explicit nested loop in the source. The program sorts the resulting triples to implement the mathematical set contract.

Chez Scheme constructs the Cartesian product recursively. The product of an empty list of domains consists of the single empty assignment. This base case gives each available head slot one suffix to extend at the last recursion level. A higher-order function builds predicates from the constraints; a separate filter applies every predicate to each tuple. The product and rule layer can be tested independently.

JavaScript uses an integer bit set with one bit per possible assignment. The rank of a triple is sixteen times A plus four times B plus C. Each available-slot choice and each individual rule describes a set of ranks. Feasible ranks are the intersection of the three domain sets and all active rule sets. BigInt lets the implementation keep all 64 bits without a 32-bit truncation. Set membership does not use timing or random behavior. The final enumeration walks ranks in increasing order, which is lexicographic order for these three radix-four digits.

## Lab 2 · Reject a prefix for a sound reason

Suppose A has been fixed at slot two and AB is a conflict. B can be in slots two or three. What can be removed immediately? What changes if there is also a rule saying B must occur strictly before A?

Solution. Conflict removes slot two. Strict B-before-A then removes slot three, because three is not smaller than two. That prefix is impossible irrespective of C. The Python solver's narrowed domain becomes empty. Prolog rejects the same assignment using its pair goals. Haskell and Scheme filter it from the product. JavaScript intersects with masks that clear both bits for those choices. These five executable paths use the same feasibility predicates. Lean's [`pairRuleMeaning`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L72) expands the pair rule into its three implications, and [`rejectPrefix`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L66) proves that a failed AB check cannot be rescued by C.

# Chapter 3 · Prove why a finite search is complete

Start with one domain. Slot membership means the slot comes from range zero through three and the availability bit is set. This equivalence is [`domainExact`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L47). The Cartesian-product list includes a triple if and only if its three components are in their respective domain lists. For the forward direction, membership gives a witness at each nested generator. For the reverse direction, the three slot membership facts supply those witnesses directly.

Filtering the product adds exactly one condition: the combined rule predicate is true. The theorem [`exactMembership`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L50) joins the domain equivalence, product witnesses and filter predicate. Soundness then says every emitted triple satisfies the contract. Completeness says every satisfying triple appears. These are opposite directions of the same membership result. Checking five solvers against test cases does not prove their correspondence on arbitrary inputs. The Lean result is a proof about its executable reference and the declared contract.

You can also prove that encoding ranks cannot collide. Remainder modulo four isolates C. Taking away C and dividing by four leaves a number whose remainder modulo four gives B. The remaining higher digit is A. The formal [`rankUnique`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L89) theorem assumes the low two digits of each rank are each below four. Under those hypotheses different assignments cannot share a bit in the JavaScript representation.

For three tasks and d slots, enumerating the entire product costs O(d cubed) candidates and constant pair checks for each candidate. Writing k solutions requires O(k) output space. Forward checking can reject an entire suffix tree early, but still reaches all leaves in the unrestricted case. The Scheme implementation materializes the product; the Haskell list permits lazy enumeration. The JavaScript bit set is tiny because the universe has only 64 entries. Expanding to n tasks makes a dense bit set require d to the power n bits. The toy experiment is not a performance ranking across those representations.

## Lab 3 · Make unsatisfiability visible

Give one calendar with no solutions because of an empty initial domain and another calendar with nonempty domains and impossible constraints. Also give a case where all three sessions share a slot legally.

Solution. An A-domain mask of zero makes the product empty. With all domains set to 15 and precedence mask five, A must be strictly before B and B must be strictly before A. Both inequalities cannot hold. Finally, domain masks four, four and four admit A, B and C all in slot two if the conflict and precedence masks are zero. Enabling the AB conflict removes that sole solution. The five runnable solvers on the bundled calendars all preserve the empty-result rows. Lean's [`emptyCases`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L110), [`strictDirectionsConflict`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L77) and [`sharedSlot`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L112) check the corresponding mathematical examples.

# Chapter 4 · Compare sets and record what was tested

The corpus contains 652 case rows. Twelve were chosen by hand, 512 enumerate all combinations of conflict and precedence masks with full availability, and 128 are seeded cases with fluctuating domains and rule masks. The systematic family collects interactions between edge choices. The seeded family extends coverage to restrictions on available slots, including empty domains. The seed and generator are recorded.

The five primary implementations and the extra Lean reference produce the same serialized answer for every row. The resulting corpus has 426 empty sets and 2,308 solution tuples. An independent exhaustive Python oracle verifies each set against a direct satisfaction predicate that constructs masks from the actual relations in the tuple. The verifier also injects a deliberately wrong output with the correct solution count. It rejected that output and identified a concrete differing case.

Cases five and six both have sixteen schedules. The former requires A equal to zero and the latter requires A equal to one. Their assignments are disjoint. A summary of counts would pass an incorrect substitution. Canonical output makes text comparison sufficient here, because the tuple order and edge conventions are fixed. In a different project you might collect assignments from concurrent producers, in which case you would need explicit normalization before comparing bytes.

The chosen families are deterministic and small. There are no timing measurements and no estimates about the distribution of real calendars. The fixture set exhausts the stated rule masks for full availability, rather than exhausting all availability-mask combinations. That distinction tells you exactly where the research result can be replicated or strengthened.

## Lab 4 · Detect an equal-count difference

Explain how to design a regression test for a serializer that gives B's availability mask the position of A's. Give a small input where the count might stay the same but the set must change.

Solution. Give A only slot zero, B and C all slots and no constraints. A correct serializer has sixteen triples starting with A equal to zero. If the restricted mask moves to B, sixteen triples now have B equal to zero. A tuple such as (0,1,1) belongs to the first set and is missing from the second. The five comprehensive outputs use exact ordered tuples, not counts. The included independent test already checks a same-count substitution for another case pair, and [`sameCountDifferentSets`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L115) proves that the two fixture lists have equal lengths and different contents. [`rankUnique`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02U-one-puzzle-five-ways/lean/Timetable.lean#L89) explains why a tuple substitution also changes the bit set.

# A research question you can test

Does adding forward checking reduce work across different calendar families? Define a work unit first, for example one candidate pair test, and count it without including parsing or serialization. Freeze families with dense domains, nearly empty domains and precedence cycles. Verify complete agreement before comparing the work. Then report the counts separately per family. A family in which pruning scans more candidates than the baseline is a counterexample to a universal reduction claim. This design is a better starting point than measuring elapsed time in five processes with different startup behavior.

# Reproduce the edition

The README has the pinned interpreter versions, per-language entry points and one command to run the full comparison. The checks validate the exact complete outputs, the explicit fixtures and the negative control. The Lean library and Verso project compile independently. The construction in Lean applies to the stated finite model. The five language implementations are connected to it through executable comparisons and the independent oracle.

# Primary references

[Python 3.12 data structures](https://docs.python.org/3.12/tutorial/datastructures.html) documents the list and generator idioms. [Haskell 2010, expressions](https://www.haskell.org/onlinereport/haskell2010/haskellch3.html) defines list comprehensions. [GNU Prolog 1.5.0 Manual](https://gprolog.univ-paris1.fr/manual/gprolog.html) documents the relational primitives. [R6RS Scheme libraries](https://www.r6rs.org/final/html/r6rs-lib/r6rs-lib-Z-H-12.html) defines the bitwise operations. [ECMAScript, BigInt](https://tc39.es/ecma262/#sec-bigint-objects) specifies the unbounded integer type. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proof language.
