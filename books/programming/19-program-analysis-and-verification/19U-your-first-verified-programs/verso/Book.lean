import VersoManual
open Verso.Genre Manual

#doc (Manual) "Your First Verified Programs" =>
%%%
authors := ["AItoBit"]
%%%

# Connect a test and a theorem

Suppose a list of marked observations contains the value two twice. Reversing the order should neither delete a duplicate nor introduce a new item. Inserting another observation in order should increase length by one. Searching should report exactly whether a value occurs. A handful of examples can reveal mistakes, but we also want a proof that ties each observation to a property of all intended inputs. This book implements three small functions in Lean and uses induction to connect them to their specifications.

You need functions, lists and the difference between a Boolean and a proposition. All algorithms and proofs use Lean 4. The examples execute the same definitions they refer to. This removes a translation step that could arise if the verified model were written separately from the implementation. The compiler and runtime are still separate components from the kernel's check of the mathematical proofs.

# Reverse with a useful accumulator invariant

The specification for reversal works on the head and tail. Reverse the tail and append the head as a one-element list. On input one, two, two, four it gives four, two, two, one. The empty list is the base case. Each reduction shortens the first list. Implementing the specification literally can incur quadratic work because it appends a singleton to a repeatedly growing list.

The accumulator version takes the current head and pushes it onto the accumulator. It then processes the tail. On the same input, the accumulator grows from empty to one, then two followed by one, then another two, then four. When no input remains it returns the accumulator. Each push takes constant work for linked lists. Processing all n entries therefore takes linear work, creates n new list cells and supports a tail-recursive implementation.

To prove correctness, do not start by claiming that an empty accumulator yields a reversed list. The recursive call will have a nonempty accumulator, making such a hypothesis too weak. Strengthen the statement: for all input and accumulator lists, the result is the specification reversed input followed by the original accumulator. For an empty input both sides are the accumulator. For a cons cell, the induction hypothesis applies to the tail and the accumulator with the head added. Associativity of append gives the desired result. This is `accumulator_correct` in the proof library.

# Prove what reversal preserves

Specifying an order alone is often not the offer your caller needs. Length and membership are independent checks that can diagnose an implementation. For length, each cons step in the specification appends one value and so increases length by one. The proof `spec_length` uses the induction hypothesis on the tail and the length of an append. Substitute the accumulator equality with the initial empty accumulator to get `reverse_length`.

For membership, a value occurs in the reversed tail with the appended head precisely when it equals the head or occurs in the original tail. The order of those disjuncts has no semantic effect. The `spec_membership` proof and the empty-accumulator specialization `reverse_membership` check this statement. Membership is weaker than multiplicity. For example a function that silently removes repeated entries preserves the set of members. The exact accumulator theorem and the duplicate fixture address the stronger claim about this implementation.

# Insert while preserving order

Insertion on natural numbers reads the head of a list. If the inserted value is no greater than the head, place it before the whole list. Otherwise keep the head and recur on the tail. The empty input returns a singleton. This rule puts a duplicate before the first equal value and preserves all existing entries. Inserting two into one, two, four gives one, two, two, four.

The length invariant says the new list contains exactly one additional cell. Its proof follows the branch structure. In the first branch the list is prefixed by the new value. In the second branch the tail grows by one and the original head is preserved. The membership invariant is that a value occurs afterward exactly when it equals the inserted value or occurred before. Again, each branch exposes a relevant head and uses the induction hypothesis on the remainder.

Order preservation needs a precondition. An input list is sorted here if every earlier member is at most every later member, expressed by Lean's pairwise order. When inserting before the current head, transitivity shows that the new value is at most every old member. When inserting in the tail, the old head remains at most its original tail members and at most the new value. The membership theorem supplies those alternatives. The tail is ordered by induction. The theorem `insert_sorted` checks this proof. It cannot turn an arbitrary unsorted input into a sorted list by inserting one item.

# Search against a proposition

The search returns a Boolean. On empty input it returns false. Otherwise compare the target with the head. A match returns true and terminates immediately. A mismatch recurs on the remaining list. The theorem `search_spec` states that a true result is equivalent to list membership. Proof by induction considers exactly the same two branches. This is an instance of connecting an executable answer to a logical question.

Search and insertion take linear work in the worst case, with earlier stopping when the head determines the outcome. Insertion also copies the visited prefix. Reversal examines the entire input. These are operation-count arguments for linked lists. This study runs examples for length and membership and records outcomes. It does not use those outcomes to infer timing on hardware or behavior of other runtimes.

# Exercises and worked solutions

**Keep both duplicates.** Reverse one, two, two, four. The solution is four, two, two, one. Each input element becomes the head of the accumulator once. `reverse_exercise` evaluates this exact fixture. `accumulator_correct` explains why the executable matches the specification for any input of the same type.

**Insert at the first suitable point.** Insert two into one, two, four, and then insert three into an empty list. The results are one, two, two, four and a singleton containing three. The first comparison passes over one and stops at the existing two. The empty branch adds one cell. `insert_exercise` checks the main example, `insert_length` and `insert_membership` give invariants, and the executable observes both lists. The original sortedness premise permits applying `insert_sorted`.

**Look for present and missing values.** Search for two after inserting it into one, four. Then search for three in the reverse of one, four. The answers are true and false. The membership invariant establishes the first, and reversal membership preserves the absence in the second. `search_exercise` and the Lean executable check the exact outcomes. The empty-list search supplies a separate negative case.

# Find an observation that separates specifications

Would tests checking only membership and length catch a program that rotates its input rather than reversing it? A rotation can preserve both properties. Build a list with at least three distinct positions and compare exact order against the specification. One matching example is weak evidence for equivalence. A counterexample refutes equivalence on that input, while a proof of exact equality covers all admissible lists. This is a practical reason to state multiple relevant properties and to test the strongest one you actually need.

Run `bash code/check.sh` to compile the kernel-checked declarations and execute the examples. The [Lean 4.19 list reference](https://lean-lang.org/doc/reference/4.19.0/Basic-Types/Linked-Lists/) documents the constructors and operations used here. The evidence files report the tool version, checked declarations and evaluated cases.
