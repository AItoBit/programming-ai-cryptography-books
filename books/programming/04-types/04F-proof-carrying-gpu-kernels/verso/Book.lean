import VersoManual

open Verso.Genre Manual

#doc (Manual) "Proof-Carrying GPU Kernels" =>
%%%
authors := ["AItoBit"]
%%%

04F · A research lab in types and compilation. Which part of a tiled copy can we check before launching it? We will give a producer permission to suggest a grid and a consumer a small function that can reject it. A Lean theorem connects acceptance to a precise guarantee about addresses. We will then trace that guarantee as far as the available compiler evidence allows.

You should be comfortable with indexed arrays, integer division and a conditional branch. A block is a group of GPU threads, and a grid is the collection of blocks issued by a launch. We identify a thread by its block coordinates and its coordinates within the block. The experiment runs on a CPU. It includes offline GPU compilation and reports no GPU execution times.

# A plausible result from the wrong row

Consider a rectangular array with 17 rows and 21 columns, stored contiguously in row-major order. We number rows and columns from zero. To reach row r, skip r complete rows. Moving another s elements gives offset r times 21 plus s. The last legitimate cell is (16,20), at offset 356. There are 357 elements.

Now imagine a thread asking for cell (0,21). Its offset is 21, comfortably below 357. Yet it reads the first entry of the next row. If that entry equals the value you expected, a numerical comparison can miss the error. A test of the final flat address alone cannot establish that the thread owns a valid logical cell.

Split the copy into rectangular tiles of eight rows and sixteen columns. A block owns one tile. Thread y runs from zero through seven and x from zero through fifteen. With block coordinates by and bx the intended row is 8 times by plus y, and the column is 16 times bx plus x. Blocks at the bottom or right can extend beyond the matrix. A mask is a predicate that suppresses the memory operation for those extra lanes.

## Exercise 1 · Trace the lower right block

Find the grid, count the active threads of its last block, and locate the first column outside the last row. Predict the result if a programmer changes the strict column test to allow equality.

Hint. Compute the first row and column of block (2,1) in row-column order before counting threads.

Solution. Two eight-row blocks cover sixteen rows, leaving one. Two sixteen-column blocks cover 32 columns. We need three blocks vertically and two horizontally. The last starts at (16,16). Only y equal to zero and x from zero through four are valid. Those five threads write offsets 352 through 356. At x equal to five the column becomes 21. The offset is 357, exactly one beyond the allocation. The arithmetic is checked by `exercise1_edge`. The host trace checks that the original mask writes each of the 357 cells once.

# A compact contract

The producer sends seven fields. In order they are the row count, column count, vertical grid size, horizontal grid size, source capacity in elements, destination capacity in elements and a flag indicating whether the kernel checks both coordinates. The tile is fixed in the policy. A certificate carries a claim about a particular launch. The receiver must bind those fields to the actual arguments, buffers and kernel variant before using the result.

```
-- rows, columns, grid y, grid x, input count, output count, mask
def edge : Tile.Cert := .mk 17 21 3 2 357 357 true
example : Tile.check edge = true := by decide
```

A policy is a condition under which we are prepared to accept a program. For one dimension, call the extent n, the number of blocks g and the tile size t. All three are positive. We impose a grid cap of 65,535 on each axis as a conservative limit for this study. Our grid must satisfy two inequalities.

```
(g - 1) * t < n
n <= g * t
```

The second inequality gives coverage. The first says that removing the last block loses at least one cell. Together they select the least covering grid. This matters when comparing schedules because redundant empty blocks can consume launch resources. A masked kernel with extra blocks can still have safe accesses. We deliberately decline that larger class.

If there is no mask, we also require g times t to equal n. Finally, each buffer must hold at least rows times columns elements. The predicate `axis` implements the one-dimensional checks and `check` combines them. The generator in `code/generate.py` proposes the ceiling quotients. The checker uses only comparisons and products, so it need not trust the generator's division.

## Exercise 2 · Remove the mask

For the grid in Exercise 1 keep the capacities unchanged and switch off the mask. Will a larger allocation alone get the certificate accepted?

Hint. Locate the first failing equality before considering the buffer sizes.

Solution. The launched extents are 24 and 32. Neither equals the corresponding logical extent. A longer allocation could conceal an invalid address from a physical memory checker while leaving a logical indexing error untouched. Our policy rejects the plain launch for any capacities. `exercise2_no_mask` checks the original instance. In `trace.cpp` the plain addresses are computed to expose the invalid lanes, but none of those lanes is dereferenced.

# From a Boolean to a theorem

A Boolean check gives an answer for one input. We want a statement that holds for every accepted input. For natural row and column coordinates r and s, the proposition `visits` requires r below the launched height and s below the launched width. If the flag is true, it additionally requires the two logical bounds. That final implication models the path entering the guarded load and store. It is an assumption about the executed path that the backend must respect.

First prove the one-dimensional lemma. With a mask the path condition directly supplies the logical bound. Without a mask, acceptance implies that the launched extent equals the logical extent. Replacing the former by the latter in the launch bound gives the desired inequality. These are precisely the two cases of `axis_safe`.

Next let h and w be the logical dimensions. For a live lane we now have r less than h and s less than w. Add r times w to the second inequality. This makes the offset strictly smaller than (r + 1) times w. Since r + 1 is at most h and multiplication by w preserves order on natural numbers, the offset is strictly smaller than h times w. The proof `offset_lt` uses each of these steps. The capacity tests finish both claims in `access_safe`.

This reasoning takes place in the natural numbers. The implementation uses unsigned 64-bit arithmetic for offsets. Our caps give at most 524,280 rows and 1,048,560 columns. Even the last byte of a live four-byte element fits below 2 to the power 64. The theorem `byte_bound` checks the bound on four times the offset plus three. A valid base pointer, alignment, allocation lifetime and space for the entire object remain obligations of the caller.

## Exercise 3 · Keep one allocation short

A producer allocates 357 input elements but only 356 outputs for the masked 17 by 21 copy. Give a failing thread and explain why the mask cannot save the store.

Hint. The last cell is legitimate.

Solution. Thread (y,x) equal to (0,4) in block (2,1) accesses offset 356. Its input exists. Its destination ends at offset 355. Suppressing that store would break coverage, while executing it would violate the output contract. The destination inequality rejects the certificate. Lean checks the rejection in `exercise3_short`.

# Prove that nothing goes missing

A kernel that never writes anything has no out-of-bounds store. It is a poor copy. To rule out that failure in the model, choose any logical index i in a dimension of extent n. Divide by the positive tile width t. Set the block to the quotient and the lane to the remainder. The remainder is below t. The bound i less than n together with n at most g times t makes the quotient less than g. The division identity reconstructs i exactly.

The theorem `locate` provides this witness on one axis. Applying it once per axis yields `coverage`. Any putative second owner must have the same quotient and remainder by `owner`, first for the row and then for the column. Conversely, `lane_lt` shows that legal block and lane coordinates stay below the launch extent. These statements identify the unique thread responsible for a logical cell under the specified launch. Proving that a compiled instruction actually copies its value is a separate task.

For fixed-width counts the checker uses a constant number of operations per certificate, independent of the number of cells. With arbitrary precision naturals the cost of each multiplication depends on operand size. The host oracle takes a different approach. It visits 128 lanes per block and allocates one counter per logical cell. Its running time grows with the launched rectangle and its auxiliary storage with the logical one. The independent enumeration is particularly useful for testing the correspondence between a formula and a concrete indexing function.

## Exercise 4 · Reject a safe proposal

Take an 8 by 16 matrix, a mask and two vertical blocks instead of one. Does any extra thread touch memory? Which policy condition rejects the proposal? Give a policy change that would admit it.

Hint. Compare the purpose of the two launch inequalities.

Solution. The additional block starts at row eight. Every thread in it fails the row test. The first inequality nevertheless requires eight to be less than eight, which is false. `exercise4_extra` checks the rejection. Dropping minimality for masked launches would admit this example. The bound and coverage arguments above use the upper cover and the guard, so this relaxation would require revisiting how we charge wasted lanes, even if the core safety argument survived.

# Follow a guard through two implementations

Open `code/copy.mlir`. A memref describes an array together with its element type, dimensions and layout. The question marks in `memref<?x?xf32>` leave both dimensions to be supplied at run time. The kernel reads them from the source. It relies on the destination having exactly the same shape. Even a destination with more elements can violate this requirement if its row width differs.

In the canonical listing, find the two unsigned comparisons of a coordinate with a dimension. The instruction `arith.andi` combines their results, and `scf.if` encloses the load and store. A valid MLIR program can still have an out-of-bounds access. To see the gap, imagine replacing the column dimension with the height of a tall, narrow array. Both quantities have the expected index type. An index can pass the substituted test and still exceed the width.

The CUDA version in `code/copy.cu` shares a header with the host simulator. Its masked specialization returns early when either coordinate is too large. The logical equivalence in `falls_through` connects this negative test with the two positive comparisons in the MLIR version. Under the block and lane bounds, `guarded_store` combines that equivalence with the certificate theorem.

Read the entry containing `ILb1E` in `evidence/copy.ptx`. This is the intermediate assembly emitted by our CUDA compiler for the masked specialization. A pair of `setp.ge.u64` tests feed an `or.pred`. There is an interesting scheduling choice here. The compiler computes the linear index before taking the conditional branch. Follow the branch target. A failing lane skips both global memory operations even though it has computed an index. Demanding that all arithmetic follow the guard would reject this listing for the wrong reason.

The plain entry has no such branch. A consumer who accepts a masked certificate and then dispatches the plain entry has broken the contract. The descriptor must travel together with the choice of entry point and the actual grid. The two source files were written separately. We ran MLIR verification and canonicalization on one and used NVCC to generate PTX and a device binary from the other. The PTX is evidence about the CUDA implementation only.

## Exercise 5 · Change one connective

A reviewer proposes returning early only when both coordinates are too large. Find a lane that passes the modified check, aliases a real cell and violates the logical contract. Would a test that merely traps addresses outside the allocation detect this lane?

Hint. Revisit the first row of the 17 by 21 array.

Solution. In block (0,1), take (y,x) equal to (0,5). The column equals 21 while the row is valid. The conjunction is false, so this lane proceeds. Its address equals that of (1,0). A bounds check on the whole allocation accepts the address. It takes a coordinate check or a count of the owners of each cell to detect the error. The counterexample is executable as `exercise5_wrong_guard`.

## Try to break the simulator

The CPU oracle and the CUDA kernel include the same header. This is convenient, yet agreement between two users of one function can give false confidence. We need an observation that could disagree with the function. In the simulator we compute the intended coordinates independently from the loop variables. After calculating a candidate offset we divide it by the true width. The quotient must recover the row and the remainder must recover the column. We also count owners. If any count differs from one, coverage or uniqueness has failed.

Consider changing the row stride from the width to the height. On an 8 by 16 rectangle the first cell of the second row should have offset 16. The mutant produces 8. This still lies in the buffer and both implementations of the template can agree on it. The inverse check recovers row zero and column eight. A guard test alone would have missed the defect. On a square array even the inverse check would miss this change. This explains why the data include asymmetric shapes.

The test in `code/test_faults.py` makes four isolated copies of the shared header and recompiles a host probe for each one. The first accepts a column equal to the width. The second requires both coordinates to be bad before returning early. Both fail the guard comparison. The third uses the wrong stride. The fourth places successive horizontal tiles fifteen columns apart. Both fail the address comparison. The unmodified implementation completes all sixteen shapes.

Now imagine changing the launch so that there are two layers of blocks along z. Every x and y coordinate would still satisfy the same inequalities. Each logical cell would have two owners. The model fixes the third dimension to one and has no field describing it. A correct integration must check this launch restriction as well as running the descriptor checker. The experiment is a useful reason to keep the calling convention next to the proof.

# Count the accepted launches

A proof of a conditional statement invites a practical question. How often do its premises hold? Before interpreting the result, decide what receives one vote. Here the unit is a matrix shape. Use the same shapes and exact buffer sizes under both policies. Each shape receives the minimal grid. We measure the share for which the checker accepts and Lean verifies the resulting access theorem.

The data file separates four worked examples from twelve further shapes. The latter include aligned grids and one-cell tails. They were chosen to probe the boundaries of a known rule. They are held out from the worked examples, with no claim of random sampling or blind evaluation. The generator emits a closed equality for each decision. A positive case also receives an access theorem quantified over all live coordinates. A mistaken prediction makes the corresponding Lean equality fail to compile.

The four unmasked successes among the twelve are 8 by 32, 16 by 16, 24 by 64 and 32 by 128. All twelve masked proposals succeed. Count rejects too. Omitting the eight negative decisions would obscure the effect of the policy. There are 32 decisions across both splits and 21 accepted cases. The scope of each success is the model specified above.

The host simulator independently enumerated 142,121 live writes on the twelve reserved shapes. For each shape, every logical index appeared once. The extra lanes in the plain computation were counted without touching the corresponding addresses. This experiment would expose a mismatch in which the shared header used a different tile width from the grid builder. It cannot detect an error introduced solely by the device compiler.

## Exercise 6 · Change the denominator

For the 257 by 513 matrix calculate the number of lanes that the guard discards. What happens to an aggregate based on output elements if this single shape is removed?

Hint. Round each dimension separately.

Solution. Both grid axes have 33 blocks. Multiplying 33 by 33 by 128 gives 139,392 lanes. Of these, 131,841 have work, leaving 7,551 extra lanes. Removing the shape removes more than 92 percent of the live writes. Only 10,280 remain. Its influence on a shape-weighted proportion is one vote in twelve. See `exercise6_charge` and the final row of `evidence/trace.csv`.

# Measure what the consumer pays

A system that already trusts the generic theorem can evaluate a small decision for a new descriptor. An auditor rebuilding the proof file pays for parsing, elaboration and kernel checking as well. These are different operations. We timed both in an x86-64 virtual environment reporting an AMD EPYC 9V74 processor with Lean 4.19.0.

In `lean/Measure.lean`, the interpreter first counts the accepted proposals. Each timed batch makes 1,000 passes over the twelve reserved pairs. The monotonic timer surrounds the loop and accumulation. Printing occurs afterwards. We discarded one warm-up batch and kept seven, each containing 24,000 decisions and 16,000 acceptances. Divide the elapsed nanoseconds of each batch by 24,000, then take the middle of the seven quotients. The median was 2,825.10 nanoseconds per decision, with a range of 2,732.25 to 3,244.25. This includes interpreter and loop overhead.

For the other measurement, start a fresh single-worker Lean process on `Certificates.lean` with the imported bounds library already built. Discard one warm-up and keep three wall times. They were approximately 12.005, 10.161 and 10.935 seconds. The median of 10.935 seconds covers the entire mixed file, including startup and imports. Dividing by the number of successes would charge negative cases to successful ones. Other build activity shared the environment. The observed range is descriptive and cannot predict a production deadline.

## Repeat before extrapolating

We ran the complete reproduction script again from a fresh temporary directory. The regenerated certificates, axiom report and write counts matched byte for byte. The median interpreted decision now took 3,066.24 nanoseconds. Individual batch averages ranged from 2,661.71 to 9,992.38 nanoseconds. The median wall time for the full file dropped to 2.267 seconds across runs of 2.467, 2.267 and 1.871 seconds. See `evidence/replication.log` for the integer measurements.

What changed? The repeat used a local memory-backed copy of Lean's core files. Concurrent work and filesystem cache state were uncontrolled. A faster file check alongside a slightly slower median decision makes it particularly risky to treat either ratio as a change in proof complexity. To distinguish an import cost from a cost per theorem, first measure a file importing only Bounds. Then time files with one, two and four copies of the generated obligations under fresh names. Interleave both storage locations within each run. A fixed import overhead predicts an intercept shift. A cost in processing each case predicts a change in the slope. A mixture is possible.

This distinction changes a deployment decision. For a known template with shapes supplied at runtime, check the descriptor at dispatch and reuse the audited generic theorem. For an independently archived build, retain the generated proof file too. Rerunning the consumer on every lane would turn a once-per-launch cost into a cost proportional to the grid, discarding the main benefit of the universal theorem.

## Reproduce the study

Run the following from the volume directory. The first command checks the archived counts and selected compiler output. The second rebuilds the proofs, host simulation and offline compiler artifacts in a temporary directory, using the tool versions and paths described in the accompanying guide. The last command reruns the isolated fault tests.

```
python code/review.py
bash code/reproduce.sh --time-proofs
python code/test_faults.py
```

A useful replication would freeze a new list of shapes from an independently specified workload before computing the grid. Predict that exact tiling accepts fewer than half of them. A batch dominated by multiples of eight and sixteen can refute that prediction without contradicting any theorem here. For a cost experiment compare interpreted and native decisions in alternating order on the same machine. Preserve each batch and verify the accepted counts before comparing time.

# What a consumer still has to trust

In George Necula's [Proof-Carrying Code](https://homes.cs.washington.edu/~mernst/teaching/6.893/readings/necula-popl97.pdf), POPL 1997, the consumer derives a safety condition from the program and checks a supplied proof. Our compact certificate concerns a launch of a known template. We have no extractor that recovers a verification condition from a device binary. An arbitrary new binary cannot acquire a safety guarantee by attaching one of these descriptors.

The consumer still relies on faithful translation of the indexing expression, preserved control flow, valid disjoint buffers of the declared layout, matching launch arguments and the runtime and hardware. A deployment would need to reject a descriptor bound to the wrong binary, recheck dynamic arguments and protect the allocations through completion. Nothing in the timing study quantifies the cost of those obligations.

## Primary references

For the mapping of blocks to threads consult the [CUDA C++ Programming Guide, release 12.8](https://docs.nvidia.com/cuda/archive/12.8.0/cuda-c-programming-guide/index.html#thread-hierarchy). The [MLIR GPU dialect](https://mlir.llvm.org/docs/Dialects/GPU/) describes block and thread identifiers. The [MemRef dialect](https://mlir.llvm.org/docs/Dialects/MemRef/) specifies the in-bounds requirement on loads and stores. The online references were consulted on 30 December 2026. The recorded compiler outputs use LLVM 19.1.7 and CUDA 12.8.93. Reinspect the control flow when changing either version.
