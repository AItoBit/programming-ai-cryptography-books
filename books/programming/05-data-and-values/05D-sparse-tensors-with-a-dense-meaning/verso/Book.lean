import VersoManual
open Verso.Genre Manual
#doc (Manual) "Sparse Tensors With a Dense Meaning" =>
%%%
authors := ["AItoBit"]
%%%

05D · Write a compressed row format for rank-two integer tensors, check both round trips, and measure storage across controlled sparsity levels.

# Store the locations that carry values

Imagine saving a matrix in which most entries are zero. A dense matrix gives every coordinate a slot. A sparse format lists the nonzero coordinates and supplies zero implicitly for everything else. It is easy to describe the two ideas and harder to guarantee that converting back cannot drop a value, introduce a duplicate, or shift an empty row.

We implement compressed sparse rows in Julia using integer values and one-based columns. Lean models a valid row as a sequence of zero gaps separated by nonzero values, with a final zero tail. It bridges the gap model to absolute indexed entries. We restrict attention to explicit dimensions and exact integers. Floating-point zeros, NaNs, alternate zero conventions, duplicate summation and sparse higher-rank layouts are outside the experiment. Before reading, know rectangular indexing, array slices, induction on lists and equality of finite sequences.

# Chapter 1 · Define a canonical row format

Store the number of rows and columns, a vector of row pointers, one column array and one value array. If the matrix has R rows and K nonzero entries, the pointer vector has R plus one entries. Its first pointer is one. Its final pointer is K plus one. Row i uses the half-open interval from pointer i to the pointer at the next row index. An empty row repeats the pointer. Within each interval all column indices are strictly increasing, in the range one through the number of columns. Every stored value is nonzero. The pointers never decrease and never leave the closed interval from one to K plus one.

These rules exclude ambiguous encodings of the same row. A duplicate column could be accidentally overwritten if decoding simply scattered values, and a stored zero could be retained or discarded by different encoders. Reject both. Julia validates all invariants before allocating the dense result. The struct itself holds mutable Julia arrays, so callers who modify them must validate the new row state again. A valid row does not imply that an externally supplied width is affordable to materialize.

Lean's gap representation measures how many zeros precede the next nonzero value before recursing on the remainder. The width is the sum of those gaps, the stored nonzero positions and the final zero tail. The theorem [`denseWidth`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L27) proves that decoding has the declared length. [`entriesBounds`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L76) proves every absolute entry lies between the base and base plus width, with the upper limit excluded. Its payload is nonzero. [`indicesStrict`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L88) proves that entries emitted this way have increasing indices. The base is arbitrary for a mathematical row. The Julia application uses one.

## Lab 1 · Preserve an empty row between two others

Encode the three rows zero, five, zero, minus three, then an all-zero row, then seven followed by three zeros. Give the pointer array, column array and value array. Explain the repeated pointer.

Solution. The pointer array is 1, 3, 3, 4. The first row consumes two slots, the middle row none, the last row one. Columns are 2, 4, 1. Values are 5, minus 3, 7. Column order is checked separately inside each row. The repeat at three means the middle row uses an empty interval and takes no entry from the last row. The Julia fixture checks all three arrays, and the Lean theorem [`layoutExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L102) checks the absolute indexed first row and the empty nonzero list for an all-zero row.

# Chapter 2 · Prove forward and reverse conversion

For a dense input scan left to right. A zero extends the leading zero gap of the remaining sparse row. A nonzero creates a new stored item with gap zero. To decode, emit the recorded zeros, then the value, and continue. The final tail reconstructs the trailing zeros and keeps the shape when the entire row is zero.

For [`denseRoundTrip`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L40), induct on the dense list. If the new head is nonzero, encoding emits that value with gap zero, and decoding reproduces it before the inductive tail. A zero increments the first gap of a sparse suffix. [`densePrepend`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L32) proves that this prefixes exactly one zero after decoding. The reverse theorem [`sparseRoundTrip`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L63) inducts on the sparse row. The zeros that precede the next nonzero are encoded back into exactly its gap. At the explicit value, the nonzero condition forces the store branch. The induction hypothesis reconstructs the remaining sparse row. This argument is valid for every row of the canonical gap type.

The theorem [`entriesRoundTrip`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L116) proves that the checked parser for an absolute indexed row reconstructs its gap record when given a matching end. Conversely, [`acceptedEntries`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L131) says that a successful parse reconstructs exactly the supplied entries and end position. [`validAccepted`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L156) proves success whenever the recursive row validity condition holds. After consuming index i, the next candidate must be at i plus one or later. This is where duplicate or decreasing indices are rejected in the model. The Julia input array layout adds the row-pointer layer and is exercised by the runtime tests. The Lean proof does not certify Julia array operations or a low-level implementation of the pointer vector.

## Lab 2 · Reject an ambiguous sparse input

Try separate rows with indices two then one, index two repeated, and one explicit zero value at column three. Which conditions fail? Why is it risky to sort or sum these automatically inside the decoder?

Solution. The first row moves backwards and the second makes no progress between entries. Both break strict ordering. The third stores an entry that the format defines as absent. Automatically sorting or summing changes the input acceptance contract and can conceal a malformed writer. The executable tests fail each specific row with ArgumentError and check both pointer errors and out-of-range indices. [`invalidExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L166) proves three corresponding rejections in the Lean row parser.

## Lab 3 · Distinguish an empty tensor from a zero tensor

Compare a zero-by-four input, a three-by-zero input and a three-by-four all-zero input. What information is required to reconstruct each one?

Solution. None contains a stored value. The first has no row intervals, the other two have three repeated empty intervals, and the latter still has four columns. The explicit dimensions and row pointers make them distinguishable. All three cases round-trip in Julia. At the row level, [`denseWidth`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L27) proves the exact length of emitted zeros and [`denseRoundTrip`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L40) recovers the dense row even when there is no nonzero entry to reveal its trailing extent.

# Chapter 3 · Account for bytes before consulting the allocator

For a matrix with R rows, C columns and K nonzeros, dense payload uses R times C signed integer words. If the value type and index type each occupy eight bytes, compressed rows use R plus one pointer words and two words per nonzero. The extra term makes the ideal sparse break-even point slightly below half density. The inequality is explicit in [`storageComparison`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L99). It compares payload words from flat arrays and assumes they contain precisely the visible data. Matrix wrappers, vector capacity, dimensions, alignment and metadata can change actual retained bytes.

On the recorded 16-by-64 matrix with 205 nonzeros, the CSR payload is 3,416 bytes versus 8,192 dense bytes. Julia's summarysize reports 9,232 bytes for the CSR object and 8,240 bytes for the dense matrix. At 512 nonzeros the CSR payload rises to 8,328 bytes, exceeding the dense payload before considering object costs. A penalty can appear earlier in the retained-size estimate than in the compact payload calculation. The experiment records Julia's object-size estimate, not process RSS or a precise allocator trace.

At 16 by 256 and 205 nonzeros the CSR payload is still 3,416 bytes, while the dense payload increases to 32,768. This case makes the role of dimensions visible while keeping the same number of coordinates. The comparison also reports the summarysize of Julia's standard sparse column format, constructed separately. Its pointer array scales with columns, while this project's pointer array scales with rows. Both formats encode the same dense integer values on these cases.

## Lab 4 · Find two different break-even answers

For 16 rows and 64 columns, pick the largest K such that the compact CSR payload is strictly smaller than dense. Then explain why the 20 percent point in the table already loses on summarysize even though the payload wins.

Solution. Seventeen plus twice K must be below 1,024. The largest allowed K is 503. At 205 nonzeros the payload computation gives 427 words, checked by [`sweepExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05D-sparse-tensors-with-a-dense-meaning/lean/SparseRow.lean#L106). The runtime object-size estimate includes a different storage representation and reports more bytes than the serialized coordinate payload; the table supplies both observations. The allocator mechanism is not isolated by these measurements. Rebuild the vectors using exact-size construction before attributing the difference to any one capacity heuristic.

# Reproduce the comparison and state the limits

Julia's test suite executes 2,576 assertions over named edge cases, invalid structures and seeded integer matrices with zero through six rows and zero through eight columns. It compares with Julia's independently built CSC representation, checks both conversions, and verifies exact columns and values for each row. The storage sweep uses 16 rows, two widths and six target densities, with a seeded selection of exact occupied positions. The CSV records all twelve matrices. No timing, random confidence interval or GPU result is implied.

Encoding a dense matrix scans R times C positions and writes O(R+K) payload words. Validating the CSR structure takes O(R+K). Materializing the dense output still takes O(RC) initialization before scattering K values. The scan traverses a column-major Julia matrix by rows in this implementation, which may matter for memory traffic. The study does not measure that effect. For workloads dominated by sparse access, operations can avoid materialization entirely, but that requires a separate interface and cost model.

A falsifiable follow-up is to test whether two-pass exact-capacity assembly moves the observed summarysize crossover toward the payload threshold. Use identical matrix dimensions and nonzero coordinates across variants. Preserve zero and negative values, enforce complete decoding equality, record container-level capacities where available and compare summarysize at every selected density. A census of stock array objects cannot certify process memory, and one counterexample where preallocation gives no benefit refutes a universal overhead claim.

# Primary references

[Netlib Templates, Compressed Row Storage](https://netlib.org/linalg/html_templates/node91.html) presents the pointer and index layout. [Julia SparseArrays manual](https://docs.julialang.org/en/v1/stdlib/SparseArrays/) documents the standard compressed sparse column oracle used on Julia 1.12.5. [Julia Base summarysize](https://docs.julialang.org/en/v1/base/base/#Base.summarysize) describes the retained-size estimate used in the experiment. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the inductive model and proofs.

