import VersoManual

open Verso.Genre Manual

#doc (Manual) "Shape Polymorphism for Tensor Programs" =>
%%%
authors := ["AItoBit"]
%%%

04D · Design a symbolic broadcast and reshape checker, prove the accepted shape transformations sound in Lean, and count how often a conservative checker rejects a valid concrete instance.

# What can a compiler know before the sizes arrive?

Suppose a tensor operation adds an array of shape batch by one by three to another of shape two by three. You would like the compiler to infer the output without specializing for every possible batch size. Later, someone adds a vector of length a to a vector of length b and expects the compiler to know that they happen to match in this run. A symbolic rule can safely accept the first case for every batch size. The second case needs evidence that will only exist at runtime under the current contract.

A shape is an ordered list of dimensions. A dimension is a nonnegative integer literal or a symbolic name with a nonnegative integer assigned at runtime. Repeated names denote the same size. The empty list is a scalar with one element. A zero extent gives an array with no elements. We study standard trailing-axis broadcasting and explicit C-order reshape of dense, contiguous arrays. We do not infer missing dimensions or make assumptions about arbitrary strides. Basic lists, integer products and equality are enough to start. The proof uses induction and permutation invariance.

# Chapter 1 · Align axes from the right

Right-align both shapes, padding the shorter shape on the left with unit axes. Compare one pair at a time. Equal sizes agree. If either is one, the other determines the output. Other unequal sizes are incompatible. A source extent of one makes every output coordinate on that axis refer to source coordinate zero. If the extent matches the output, use the output coordinate itself. A missing input axis is equivalent to a size-one axis. These rules specify the shape and index selection. They do not imply that the implementation copies a value to every position.

At compile time, treat identical literals or identical names as equal. Accept a literal one on either side. Otherwise refuse to return a symbolic result. This policy does not infer a constraint such as a equals b and does not simplify arbitrary expressions in dimensions. At runtime the actual sizes can be equal or one even though the symbolic procedure refused them.

An important corner case is zero paired with one. The output extent is zero because the singleton can broadcast to an axis with no coordinates. Computing the maximum of the two extents would return one and manufacture an index on an empty input. [`axisSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L21) proves that an accepted symbolic result agrees with the concrete rule under every size assignment. For equal symbols this follows because a function assigns the same value to the same name. When either side is a literal one, the result follows the singleton rules even if the other dimension later evaluates to one as well.

[`alignSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L52) applies the axis theorem inductively to aligned lists. When one list is exhausted the other carries through, corresponding to unit padding. [`broadcastSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L77) turns this aligned proof back into ordinary shape order. For each compatible concrete axis, [`indexSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L152) proves that projecting an in-bounds output index gives in-bounds source indices. Its hypothesis still requires an index in the output. If the output is empty on that axis, there is no index to project.

## Lab 1 · Align a scalar, a singleton and a zero

Predict the result of broadcasting shapes batch by one by three and two by three. Then predict the result for scalar against zero by b, and zero against one. Explain why a zero extent changes the construction of valid indices.

Solution. The rightmost pair is three with three, the middle pair is one with two, and the leading pair is batch with an implicit one. The output is batch by two by three. A scalar against zero by b retains zero by b. Zero against one gives zero, with no legal output index on that axis. The Python tests run all three shape rules and NumPy executes a value example and an empty broadcast. [`rankExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L133) checks the rank and zero examples at the model level. [`indexSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L152) supplies the general bounds argument.

## Lab 2 · Find a valid run the compiler refuses

Try broadcasting a vector of length a and another of length b. Then assign both names the value two and retry in the concrete oracle. What distinct observation refutes completeness of the conservative procedure?

Solution. Different names with neither written as literal one cause a symbolic refusal. The concrete pair of lengths two and two succeeds. The combined observation is a valid rejected case. Refining the compiler with a runtime guard on equality or a singleton may allow the operation, but would change what information the compiler is assuming. [`guardedExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L137) verifies this exact contrast. The Python fixture also refuses a symbolic extent paired with a literal two, even though the operation is valid when the symbol evaluates to two or one.

# Chapter 2 · Prove enough to reshape

In a dense contiguous array, reshape with an explicit target changes how indices name positions in one linear sequence. It is legal when the product of source extents equals the product of target extents. Shape equality is stronger than that requirement. For example, two by three can reshape to one by six. Shape products are exact natural numbers in our model and Python integers in the implementation.

Represent a product as a natural-number coefficient and the multiset of symbolic factors. Multiply all literal dimensions into the coefficient. Keep repeated symbolic factors because a times a is generally different from a. Sort the identifiers or their counts to get a canonical comparison. If a literal zero makes the coefficient zero, replace the symbolic part with an empty list. All such shapes have zero elements under every assignment. If a coefficient is nonzero, leave symbolic factors alone even if they might later become zero.

[`volumeFactor`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L99) proves the factorization by induction on the list of dimensions. Each literal contributes a factor to the numeric coefficient. Each symbolic axis contributes an evaluated factor. Moving a factor changes only the multiplication order. [`permKeepsProduct`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L108) proves that a permutation preserves the product, and [`volumeNormal`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L118) applies it to the normalized ordering. The zero case follows from zero multiplication. [`reshapeSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L128) uses normal-form equality to prove equal element counts under every assignment. Under the contiguous C-order assumption, the new flat index is then an in-range old flat index. [`rowMajorSlot`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L174) checks that casting an index across equal lengths keeps its number.

The Lean model sorts individual symbolic IDs. Python groups equal textual IDs with a counter and sorts the resulting distinct keys. Expanding the grouped multiset gives the same mathematical normal form up to the chosen encoding of names. This relationship is checked with exact fixtures and NumPy comparisons. No machine-checked theorem relates Python's dictionaries or NumPy's array storage to the Lean model.

## Lab 3 · Keep repeated factors

Decide whether two by a by three by b can always reshape to b by six by a. Then try to reshape a by a to a. State which assumption would make the second pair work for a concrete run.

Solution. Both of the first shapes normalize to coefficient six with factors a and b. In the second example the multiplicity of a differs. The shapes have equal volume if a is zero or one, but fail, for example, at a equals two. The checker correctly refuses that unconditional reshape. [`factorExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L141) proves the normal-form decisions, and the Python tests use actual values to check that a C-order reshape retains all 24 linear entries.

## Lab 4 · Test empty arrays and rejected dimensions

Decide whether zero by a can reshape to b by zero by b. Contrast that with a negative dimension. What happens to the product of a shape with no axes?

Solution. Both symbolic shapes have literal zero and always count zero elements, so the normalized shapes match. A negative size is outside the domain and is rejected before applying any rule. A scalar has no factors and therefore one element. [`zeroExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04D-shape-polymorphism-for-tensor-programs/lean/Shapes.lean#L146) computes the zero comparison in Lean. The Python suite tests invalid dimensions and also checks that the scalar's normal form and one-element reshapes use the multiplicative identity.

# Chapter 3 · Measure coverage without claiming universality

Enumerate rank zero, one and two over the five dimension labels zero, one, two, a and b. There are 31 labelled shapes and 961 ordered pairs. Check the same pairs under all nine assignments of zero, one or two to a and b. For each pair record whether the symbolic rule accepts, whether the concrete NumPy oracle accepts, and whether an accepted symbolic broadcast returns the correct evaluated output. The reshape oracle performs an actual reshape on a small uint8 array. It uses explicit shapes and no inferred axis.

The 8,649 broadcast cases included 6,111 valid concrete instances. The symbolic checker accepted 3,357 and refused 2,754 valid ones. The 8,649 reshape cases included 3,283 valid concrete instances. The checker accepted 1,359 and refused 1,924 valid ones. Neither checker accepted an invalid instance on this grid. These counts are over ordered labelled pairs and assignments. A pair that is valid for several assignments can count several times. The observations are exhaustive within that finite grid and say nothing about a workload's distribution of shapes. The proofs cover the specified mathematical formulas for any nonnegative assignment. They do not prove numeric kernel behavior or memory-layout rules.

For ranks m and n, trailing-axis broadcasting takes linear axis work in the larger rank. A reshape normal form scans the dimensions and sorts the distinct symbolic keys. Its symbolic work is O(r + k log k) operations for rank r and k distinct names, plus big-integer multiplication and costs for hashing and comparing names. There is no timing claim in the coverage table. It is possible for a more precise symbolic checker to consume additional time while rejecting fewer supported shapes.

A falsifiable next experiment would add an explicit disjunction guard to the broadcast checker. Generate an agreed set of bounded shapes, discard unused variables under identical rules and compare accepted concrete instances and false acceptance for every assignment. A single newly accepted invalid case refutes the correctness of the guard. If no incorrect case appears, still distinguish bounded evidence from a proof about all assignments. The same protocol could compare equating runtime dimensions with solving products for reshape. Record the rules and grid before collecting results.

# Primary references

[NumPy 2.3 broadcasting](https://numpy.org/doc/2.3/user/basics.broadcasting.html) documents right-aligned dimensions and singleton expansion. [NumPy 2.3 reshape](https://numpy.org/doc/2.3/reference/generated/numpy.reshape.html) describes explicit target shapes and traversal order. The executable reference used NumPy 2.3.5. [ONNX broadcasting](https://onnx.ai/onnx/repo-docs/Broadcasting.html) records the distinction between multidirectional and unidirectional broadcasting. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the formal inductive types and proofs.

