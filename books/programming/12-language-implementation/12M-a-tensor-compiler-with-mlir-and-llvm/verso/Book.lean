import VersoManual

open Verso.Genre Manual

#doc (Manual) "A Tensor Compiler with MLIR and LLVM" =>
%%%
authors := ["AItoBit"]
%%%

12M · Follow a matrix product with column bias from a scalar definition to native CPU instructions. You will compile three schedules, run them on the same data, and use Lean 4 to prove what the schedules preserve in an exact-integer model.

# Start with the value of one cell

A layer that multiplies a batch of inputs by a weight matrix and adds a bias has two kinds of structure. Arithmetic determines which integer belongs in each output cell. A schedule determines when to compute that cell and where to keep intermediate values. A compiler can change the schedule as long as its output agrees with the specified arithmetic.

Let A have M rows and K columns, B have K rows and N columns, and b have N entries. The output has M rows and N columns. To calculate row i, column j, multiply A\[i,p\] by B\[p,j\] for each p from zero through K minus one. Add those products to a sum initialized to zero. Then add b\[j\] once. The same bias value is used for every row in a given column. The row, column and reduction indices have distinct roles.

```
for i in 0 .. M-1:
  for j in 0 .. N-1:
    total = 0
    for p in 0 .. K-1:
      total = total + A[i,p] * B[p,j]
    C[i,j] = total + b[j]
```

That is also the structure of the independent Python reference. Python integers are exact within the sizes used here. The native implementation uses i64 and admits only extents from 1 through 128 and entries of magnitude at most one million. Each product has magnitude at most one trillion. A sum of up to 128 products, including every intermediate prefix, stays within 128 trillion in magnitude. After adding the bias, the bound is 128,000,001,000,000, which fits in signed 64-bit arithmetic. The Lean declarations `bounded_product`, `prefix_bound` and `cell_bound` prove the corresponding inequalities from the per-entry and length hypotheses.

## Exercise 1 · Trace one cell and change one input

Calculate C\[0,0\] for the first fixture. Then change only A\[0,2\] from -1 to zero. Predict the change in each column and say whether the second output row should change. Use the Python solution to run both inputs against one already-linked executable.

```
A = [[1, 2, -1], [0, 3, 4]]
B = [[2, 1, -1, 0], [1, -2, 2, 3], [3, 0, 1, -2]]
b = [1, -1, 2, 4]
```

Solution. C\[0,0\] initially has contributions 1 times 2, 2 times 1, and -1 times 3. Those sum to 1, and the bias is 1, so the cell is 2. Replacing -1 with zero increases its coefficient by one. The change in the first row is therefore B's third row, \[3, 0, 1, -2\]. The second output row depends on A's second row, which is identical in both inputs. The Lean theorem `changed_contribution` expresses the one-product difference given the two coefficients. The two fixture theorems `exercise1_original` and `exercise1_changed` compute all cells exactly.

```
original: [[2, -4, 4, 12], [16, -7, 12, 5]]
changed:  [[5, -4, 5, 10], [16, -7, 12, 5]]
```

The function `exercise1_two_runtime_inputs` submits both records in one subprocess invocation. The shipped native runner streams records and calls each of the same three linked entry points for every record. It receives matrices and bias through runtime memory; the MLIR functions contain neither fixture. Every output shown above was observed in native execution and independently recomputed by `reference`.

# Follow one compilation through its representations

MLIR organizes operations into dialects with different levels of detail. In the starting module, the baseline uses the Linalg dialect for contraction and broadcast. The other two functions are emitted as explicit Structured Control Flow operations with bounded loops. All three take buffers described by the MemRef dialect. A memref includes layout and size information as well as a reference to storage. The host provides dense row-major storage here.

The baseline allocates a temporary result and writes zero into it with `linalg.fill` before `linalg.matmul`. The named matmul accumulates into its destination. Allocating storage does not initialize its entries. A tensor version that supplies `tensor.empty` would similarly still need a fill for this accumulation. This project starts at the memref level, so the build does not run a tensor bufferization pass. Bufferization, when needed, is the conversion from tensor values to storage-backed representations.

The baseline bias operation is a `linalg.generic` with two parallel iterators, i and j. Its product and result maps are both (i,j), while the bias map is (j). This shows the dimension being broadcast without materializing an M-by-N bias matrix. The generated loop forms write the same column bias explicitly.

```
input.mlir          Linalg, SCF, MemRef and arithmetic operations
loops.mlir          contraction and broadcast expanded to CPU loops
llvm-dialect.mlir   LLVM operations still in the MLIR container
kernel.ll           translated textual LLVM IR
kernel.o            native object emitted by llc
run                 C++ driver linked with all three native entry points
```

The build script first applies `convert-linalg-to-loops`. It then converts SCF loops to control flow, expands strided metadata, converts supported operations to the LLVM dialect, and reconciles unrealized casts. `mlir-translate --mlir-to-llvmir` emits LLVM IR. `llc` emits the native object, and the C++ compiler links that object with the runner. Keeping the intermediate files gives you several inspection points. Successful dialect conversion and successful text translation are separate from executing the executable.

The `llvm.emit_c_interface` attribute requests wrappers that accept pointers to memref descriptors. The C++ declarations use those wrapper names. A two-dimensional descriptor carries the allocation and aligned addresses, an element offset, the two extents, and the two strides. For dense row-major storage, the offset of (i,j) is i times the number of columns plus j. The Lean theorem `valid_row_major_offset` bounds the offset by the element count when i and j are in range. The CPU experiment uses the observed ABI of the pinned x86-64 lowering. Other index widths or layouts require matching descriptors.

## Exercise 2 · Reject an ill-shaped request at the boundary

Feed the runner a header with M = 2, K of A = 3, K of B = 2, N = 4 and bias length = 4. Predict whether the program should try reading coefficients. Determine which check catches a bias of length three for otherwise compatible matrices.

Solution. The input contract starts with those five sizes. Each extent must be within the supported range. The next check compares the two inner dimensions. Because three differs from two, the runner exits with code 2 and the diagnostic "incompatible inner dimensions", before reading coefficients or entering any kernel. If the inner dimensions agree, the bias length must still equal the output width. The Python solution `exercise2_shape_guard` checks both outcomes and also tests an unsupported extent and an excessive entry magnitude. Lean's `incompatible_rejected` applies to any header with an inner-dimension mismatch, and `exercise2_shape` computes the specific reject decision. These are statements about the modeled guard, while the test exercises the actual driver.

# Tile the loops and carry the reduction

A tile replaces a long interval with adjacent short intervals. For width T, an outer loop visits starts 0, T, 2T, and so on while the start lies below the extent. Each inner interval ends at the smaller of start plus T and the extent. For the output axes, the loop nest groups row and column indices into rectangles. For the reduction axis, the code chunks the ordered dot product. Here K blocks are visited separately for each output cell. This ordering is a teaching example and makes the running sum easy to inspect.

A fresh sum is created for each (i,j), before the first K block. At every K-block entry, the carry equals the sum of all earlier products for the same cell. The inner SCF loop uses `iter_args` to represent that carry as a loop value and `scf.yield` to pass its updated value to the next iteration. The outer loop receives the last partial from each inner loop. Resetting the accumulator at every block would throw away earlier products.

Lean's `flatten_chunks` proves that concatenating the blocks restores the input list. `visits_indices_in_order` specializes the result to the full index interval. For positive width and sufficient fuel, `every_chunk_bounded` establishes the upper bound on block size. `fold_chunks` equates the nested carry with one fold of the flattened list. Combining both equalities yields `tiled_cell_preserves_dot`. The Lean schedule models products as exact integers and chunks as lists of ordered values. The generated SCF text implements an index-counter form of that schedule.

## Exercise 3 · Predict and test a partial tile

With extent five and width two, list all the half-open intervals and give the corresponding index lists. Explain how to check a non-square computation whose axes have different remainders. Build at more than one tile width and compare the native outputs with the scalar oracle.

Solution. The starts are 0, 2, and 4, and the intervals are \[0,2), \[2,4), and \[4,5). The last interval has one element. The Lean result `exercise3_tail` computes the lists \[0,1\], \[2,3\], and \[4\]. The Lean inequality `clamp_contains_tile` says that an index below the clamped endpoint lies below the dimension. The Python solution `exercise3_tile_tails` checks a fixed shape grid with rows 1, 2, or 5, reduction lengths 1, 3, or 6, and columns 1, 4, or 7. The grid includes the 5-by-3 times 3-by-7 example, where clamping occurs on all three axes for width two. It separately checks a result near the admitted numeric bound. Sizes vary at runtime within each built executable.

# Fuse the final bias without changing the dot product

Both the baseline and the tiled schedule first write a full temporary product and add bias in a separate pass. The fused schedule keeps the final product value for one cell, adds that cell's column bias, and stores directly to the output. B and the bias are read-only. The driver gives each result its own output allocation. In the tiled source the temporary has M times N i64 elements. The fused source eliminates that allocation and the corresponding explicit store and reload of each product. This is a statement about the source schedule. Actual cache traffic or speed depends on code generation and the machine.

Putting bias inside the per-product update would add it K times. Putting it after every reduction tile would add it once per tile. Apply it only after the final reduction iteration. Lean's `fusion_preserves_output` uses the fact that mapping the dot products and then zipping them with bias gives the same list as one zip that computes and adds each pair. `fused_preserves_baseline` combines this with exact dot preservation. For corresponding columns and bias values, the mathematical model gives the same cell in both schedules. The native comparisons test the implementation on the stated domain.

## Exercise 4 · Distinguish one epilogue from repeated bias

Use A = \[\[1, 2, 3\]\] and B = \[\[-1, 2\], \[0, -2\], \[1, 0\]\]. Compare the output for bias \[0,0\] to the output for bias \[7,-5\]. Inspect the generated tiled and fused functions. Identify where the product is stored and whether a product buffer is allocated.

Solution. The products are 2 and -2. The second result is \[9,-7\], a shift of \[7,-5\]. Lean computes the latter output in `exercise4_example`, and `bias_added_once` proves the difference between two bias choices at a fixed product. The solution `exercise4_bias_epilogue` checks the observed outputs against independent arithmetic and inspects the emitted MLIR for the tiled allocation and its absence from the fused function. In the tiled form the temporary is read during the second sweep. In the fused form the add and output store follow the K reduction for the same cell.

# Reproduce the result and inspect the boundary

From the volume directory, use Python 3.12, a C++20 compiler and MLIR and LLVM 19.1.7. On an x86-64 Debian system with the versioned tools on the path, the commands below build and test the edition's default width-two schedule. See the volume README for explicit tool overrides and the width-one and width-four runs.

```
bash code/build.sh build/t2 2
python -B code/exercises.py build/t2/run build/t2/input.mlir
(cd lean && lake build)
```

The CPU run compared the scalar oracle with three schedules for 32 inputs at each of tile widths 1, 2 and 4. That is 288 exact output comparisons, with four malformed inputs also refused for each width. The comparison counts include both variations of the requested fixture, the tail grid, the magnitude boundary and the two bias choices. The evidence log records versions and hashes for the translated IR and native executable at each width. The build uses `llc -O=0` for the native kernels and makes no performance claim.

The proof model covers exact integer calculations, index bounds, shape rejection and the mathematical tiling and fusion identities. It does not certify the Python emitter, the MLIR and LLVM conversion passes, the generated memref ABI or the compiler binary. The recorded runs establish agreement for the tested inputs on x86-64. They provide no GPU measurements.

# References and source map

[MLIR Toy, chapter 5](https://mlir.llvm.org/docs/Tutorials/Toy/Ch-5/) motivates partial lowering and the loop level. [MLIR Toy, chapter 6](https://mlir.llvm.org/docs/Tutorials/Toy/Ch-6/) follows the path toward the LLVM dialect and execution. [Linalg matmul](https://mlir.llvm.org/docs/Dialects/Linalg/#linalgmatmul-linalgmatmulop) describes the named operation and its destination. The [bufferization guide](https://mlir.llvm.org/docs/Bufferization/) explains the tensor-to-buffer boundary. [Targeting LLVM IR](https://mlir.llvm.org/docs/TargetLLVMIR/) explains conversion and translation, including the C-compatible wrappers. The [LLVM 19.1.7 release](https://github.com/llvm/llvm-project/releases/tag/llvmorg-19.1.7) identifies the upstream version used for the experiment.

The [volume directory](https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/programming/12-language-implementation/12M-a-tensor-compiler-with-mlir-and-llvm) contains the build commands, independent oracle, executable solutions, fixture, evidence and links to the Lean declarations.
