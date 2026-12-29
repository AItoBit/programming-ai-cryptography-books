import VersoManual

open Verso.Genre Manual

#doc (Manual) "Proving Tensor Rewrites in Lean 4" =>
%%%
authors := ["AItoBit"]
%%%

19D · Prove that a blocked reduction visits exactly the same terms as a scalar sum, including a short final tile. Build a checker that admits the proven rule over integers and rejects rules whose assumptions fail. Use Python and the executable Lean model to reproduce both an arithmetic error and a binary32 rounding counterexample.

# Write down the promise before changing the loop

A compiler engineer replaces a loop over a long reduction dimension with shorter pieces. The tensor expression is the same on paper, but this is a claim about an implementation. It depends on whether the new loop sees every contribution, what value it carries between pieces, and which arithmetic it uses. A proof begins by stating those choices.

We will follow one cell of a matrix product with column bias. For row i and column j, form the ordered list of products A at (i,p) times B at (p,j), with p increasing through the inner dimension. Sum that list from zero and add the column bias once. This exact-integer cell specification matches the mathematical model used in 12M. The present volume studies the legality of the transformations. The earlier native compiler and its recorded CPU experiments are separate artifacts.

An accumulator is a value that summarizes the terms already consumed. In Lean, `addAll` takes a finite list of integers and an initial accumulator. It uses a left fold, which applies the update to the accumulator and each term in order. For a list with terms x, y, and z, the fold from s is ((s + x) + y) + z. An empty list leaves s unchanged. `baseline` then adds the bias to the result of a fold starting at zero.

# Partition the indices without losing the tail

A width-two schedule on five terms uses index intervals starting at zero, two, and four. The first two reach their full width. The third stops at index five, the exclusive bound. An operational implementation can use a range of starts with step two and a clamped end. The Lean implementation instead takes two list elements, drops those elements from what remains, and repeats.

A positive width guarantees progress. The executable Lean partition also takes a natural-number fuel argument, which makes termination explicit. It begins with as much fuel as the number of terms. A nonempty recursive step consumes at least one term, so the initial fuel is enough for the intended segmentation. The zero-fuel case preserves any remaining suffix as a single block. That branch makes the flattening invariant true even for arbitrary fuel. The stronger tile-size theorem states the extra hypotheses it needs: positive width and at least one unit of initial fuel per term.

```
input:       [3, 8, -2, 9, 1]
width:       2
partition:  [[3, 8], [-2, 9], [1]]
flattened:  [3, 8, -2, 9, 1]
```

The fundamental identity is take followed by drop. Taking the first w elements of a list and appending the suffix obtained by dropping w reconstructs that list. In `flatten_tiles`, induction on fuel gives the identity for recursive tiling. The empty source yields no blocks. A nonempty source with fuel zero yields the same source after flattening its single block. With positive fuel, use the induction hypothesis on the suffix and apply the take/drop identity.

The proof `valid_tile_lengths` checks that each emitted block has positive length at most the width when the initial fuel covers the list. The suffix in a recursive step has length at most the old length minus one, which maintains the fuel bound. `nonfinal_tiles_full` shows that any block with a later block has full width. When a later block exists, the previous take left a nonempty suffix and therefore consumed a full block. Apply `no_unvisited_index` to the list of indices from zero through the exclusive upper bound. The output visits each original index in its original order.

## Exercise 1 · Check a short final tile

Use width two, terms 3, 8, -2, 9, and 1, and bias 5. Find the blocks, explain the last block length, and compute the biased result. Compare the scalar and tiled executions.

Solution. The first blocks are (3,8) and (-2,9). Only one term remains, so the final block contains 1. The block sums are 11, 7, and 1. The unbiased sum is 19 and the biased result is 24. `exercise1_tail` and `exercise1_total` compute those facts using the Lean definitions. `short_final_tile` checks the partition, its flattened order, and the result in Python. Also try an empty list or a width greater than the list length. The former returns the bias and the latter yields a single block for a nonempty source.

# Carry the previous tiles into the next tile

The index proof is only half of the rewrite. It establishes which entries reach the new program, while the carry proof establishes what the program does with them. In the tiled computation use a left fold over blocks. Each update runs the original update on all terms in that block, starting at the carried accumulator. The state at a block boundary is exactly the state reached by evaluating the prefix of terms before that block.

A fold on an appended list first folds the left part, then folds the right part starting from that returned accumulator. Induct on the list of blocks to obtain `carry_flatten`. Combining it with `flatten_tiles` proves `tiled_preserves_integer_sum` for every input list and every initial integer. The proof never changes the sequence of additions. It is stronger than a statement that two regrouped sums happen to agree over the integers. Calculating each tile's subtotal independently and reducing the subtotals would require a different proof and could change the order of rounding in floating point.

## Exercise 2 · Explain why an arbitrary carry matters

Take a starting accumulator of 7 and terms 3, 8, and -2 in width-two blocks. Find the state after each block. Explain why a proof restricted to a start of zero would fail to describe the call on the second block.

Solution. The first block advances 7 to 10 to 18. The single-term block advances 18 to 16. When reasoning by induction the theorem must apply to the second block starting at 18. That is why the induction hypothesis generalizes the initial accumulator. `exercise2_carry` specializes the generic theorem to this case. The executable solution `carry_with_initial` evaluates the same case and compares the result with Python's scalar sum using start 7.

# Give the bias a legal position

An epilogue runs after the reduction, once for each completed cell. The exact tiled definition preserves that interpretation: consume all terms, then add the bias. `tiled_preserves_epilogue` follows immediately from the sum theorem. This agrees with the rule studied in 12M that keeps the final bias add after the dot product. It does not authorize moving that add inside the per-term update.

Start with a term list of length K and bias d. Applying x plus d to each term adds K copies of d in exact arithmetic. The original epilogue adds one copy. Their difference, rewritten minus original, is (K minus one) times d. `repeated_bias_formula` proves the first equation for any starting carry by induction over the terms. `repeated_bias_difference` subtracts the epilogue. For an empty reduction the proposed rewrite drops the bias altogether. For a nonempty reduction of length one the two forms happen to agree. A rewrite admitted for arbitrary reductions needs stronger justification than a few agreeing examples.

## Exercise 3 · Reject the misplaced bias

Use A with its one row (1,2), B with its one column (3,4), and bias 5. Compare the proper epilogue with a proposed rewrite that adds 5 alongside every product. State a condition under which this counterexample would disappear.

```
products:       3, 8
epilogue:       (3 + 8) + 5 = 16
per-term bias:  (3 + 5) + (8 + 5) = 21
difference:     5
```

Solution. The inner dimension is two and the bias is nonzero, so the rewrite introduces a second copy of the bias. If the bias were zero or the inner dimension exactly one, this difference would be zero. Lean proves the numbers in `exercise3_counterexample` and refutes the universal rule in `repeat_bias_unsound`. The `exercise3_reject` theorem shows that the checked evaluator refuses the rule on every width and term list. The Python exercise calculates the invalid expression only as a diagnostic witness. The checked evaluator has no execution path for the invalid schedule.

# Name the arithmetic in the rewrite guard

The checker accepts one combination: the tiled carry rule over exact integers at a positive width. `admitted_bounds` recovers the combination and the width hypothesis from acceptance. `admitted_preserves_baseline` then proves the checked result equals the original for every term list and bias. A domain tag describes the assumed arithmetic. Supplying that tag truthfully is part of any integration. This checker has no MLIR parser and does not inspect an LLVM program.

[MLIR's Pattern Rewriter guide](https://mlir.llvm.org/docs/PatternRewriter/) describes the role of matching and applying rewrites within a compiler. A production integer lowering must account for its own type, overflow and layout semantics. LLVM also has operation-specific fast-math flags. The [LLVM language reference](https://llvm.org/docs/LangRef.html#fast-math-flags) describes the circumstances under which reassociation is permitted. The example here uses round-to-nearest with ties to even at each operation and assumes no relaxed reassociation.

## Exercise 4 · Find a binary32 sum that changes with parentheses

Let a be 2 to the power 24, b be 1, and c be the negative of a. Compute (a+b)+c and a+(b+c) with a binary32 rounding step after each addition. Give the two intermediate values as well as the final results.

```
a = 16777216, b = 1, c = -16777216
round32(a + b) = 16777216
round32(b + c) = -16777215
left  = round32(16777216 - 16777216) = 0
right = round32(16777216 - 16777215) = 1
```

Solution. Binary32 has 24 bits of significand precision when the implicit leading bit is counted. Every integer up to the magnitude 2 to the power 24 is representable. Immediately above that threshold the adjacent representable integers are two apart. The integer 16,777,217 is halfway between 16,777,216 and 16,777,218. Their significand indices on that two-spaced grid are 8,388,608 and 8,388,609. Ties to even choose the first. The exact result -16,777,215 of the inner addition on the right side has magnitude below the threshold and is representable.

The Lean rounding model covers integer arguments and intermediate sums with magnitude at most 2 to the power 25. It restores the sign after rounding the magnitude. Inside the unit-spaced region the model returns its input. In the two-spaced region an odd input is a tie and the even significand index corresponds to a magnitude divisible by four. `exact_small_magnitude` proves the first property. `ties_even_neighbour` proves that the tied result is one of the two adjacent grid points and divisible by four. `exercise4_left_intermediate`, `exercise4_right_intermediate` and `exercise4_binary32` check the calculations with the kernel. `exercise4_reject` proves that the policy rejects the binary32 reassociation rule.

On the Python side, `float_reassociation` uses the documented `struct` binary32 format at each addition boundary. Its exact integer sums are small enough for exact conversion to binary64 before packing. This reproduces the specified rounding sequence with a serialization-based experiment. It does not benchmark hardware floating-point addition. The Lean model does not cover arbitrary floating-point operands, alternate modes, signed zero, infinities, NaNs or subnormals.

# Reproduce the three kinds of evidence

Run the Python exercises and tests after compiling the Lean executable. Both implementations use the same stated domain. The Python test compares 35 integer results, 18 policy combinations and 30 signed binary32 boundary inputs against the compiled Lean executable. It also checks 168 partition-size cases and the four worked examples, with extra checks for a zero width and an out-of-model floating-point input.

```
(cd lean && lake build)
python -B code/exercises.py
python -B -m unittest discover -s code -v
lean/.lake/build/bin/rewritecheck tile 2 5 3 8 -2 9 1
lean/.lake/build/bin/rewritecheck check integer repeat-bias 2
lean/.lake/build/bin/rewritecheck fp 16777216 1 -16777216
```

The last three commands report 24, rejected, and 0 1 respectively. The kernel proofs supply the generic mathematical claims. The cross-language tests supply finite evidence that the two runnable implementations agree. The experiments make no claim about a native tensor compiler, machine-code optimization or throughput. See the evidence directory for logs and the precise hypotheses attached to each declaration.

# References and source map

The [12M companion volume](https://aitobit.github.io/programming-ai-cryptography-books/books/programming/12-language-implementation/12M-a-tensor-compiler-with-mlir-and-llvm/verso/12M.html) describes the executed MLIR and LLVM workload and its own proof boundary. [MLIR Pattern Rewriter](https://mlir.llvm.org/docs/PatternRewriter/) and [LLVM fast-math flags](https://llvm.org/docs/LangRef.html#fast-math-flags) provide the compiler context. The [Python struct manual](https://docs.python.org/3.12/library/struct.html) documents the binary32 encoding used by the experiment.

The [volume directory](https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/programming/19-program-analysis-and-verification/19D-proving-tensor-rewrites-in-lean-4) includes the code, test data, declaration links, and verified build commands.
