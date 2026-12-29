# 12M · A Tensor Compiler with MLIR and LLVM

Compile an exact-integer matrix product with column bias to a native CPU executable. Compare a Linalg baseline, an explicit tiled schedule and a tiled schedule with a fused bias epilogue against an independent scalar Python implementation.

[Read online](https://aitobit.github.io/programming-ai-cryptography-books/books/programming/12-language-implementation/12M-a-tensor-compiler-with-mlir-and-llvm/verso/12M.html) · [PDF](pdf/12M.pdf) · [Verso project](verso) · [Code](code) · [Lean 4](lean) · [Fixture](data/fixtures.json) · [Evidence](evidence)

## Curriculum and tested tools

The 12M entry on page 16 of *Programming_AI_Cryptography_2026(1).pdf* calls for CPU lowering of matrix products and bias addition and comparison before and after tiling and fusion. Its stack agrees with `languages.json`. Lean 4 is the accompanying formal model.

| Component | Tested version | Relevant files |
| --- | --- | --- |
| C++ host | GNU C++ 14.2.0, C++20, x86-64 Linux | [runner.cpp](code/runner.cpp) |
| MLIR | Debian 19.1.7, package 19.1.7-3+b1 | [baseline.mlir](code/baseline.mlir), [generator](code/generate.py), [build.sh](code/build.sh) |
| LLVM | Debian 19.1.7, package 19.1.7-3+b1 | [build.sh](code/build.sh), [emitted LLVM IR](evidence/width-2/kernel.ll) |
| Python | CPython 3.12.16, standard library | [exercises.py](code/exercises.py) and [fixture](data/fixtures.json) |
| Lean 4 | 4.19.0, commit `6caaee842e94`, core libraries | [TensorCompiler.lean](lean/TensorCompiler.lean), [Audit.lean](lean/Audit.lean) |
| Verso | 4.19.0-patch1, commit `1cd32e2f2a8d4bf66b53ded8f61ff33916553f0c` | [Book.lean](verso/Book.lean), [lockfile](verso/lake-manifest.json) |

The compiler takes a single family of kernels: rank-two row-major i64 matrices with a separate column bias. The Python emitter chooses one source schedule for each named MLIR function, and the pinned compiler lowers them through one pipeline. The tiled and fused variants are explicit schedules for this operation. The emitter does not implement a general-purpose transformation on arbitrary input MLIR.

## Build and run

Run from this volume directory. The versioned tool names default to `mlir-opt-19`, `mlir-translate-19`, and `llc-19`. With a local LLVM distribution use the environment variables `MLIR_OPT`, `MLIR_TRANSLATE`, `LLC` and optionally `CXX` to supply executable paths. The [toolchain receipt](evidence/toolchain.log) identifies the packages used. Run each pair of commands to rebuild and test one tile width.

```sh
for tile in 1 2 4; do
  out="build/t${tile}"
  bash code/build.sh "$out" "$tile"
  python -B code/exercises.py "$out/run" "$out/input.mlir"
done
(cd lean && lake build)
```

The runner accepts records beginning with five space-separated integers `M KA KB N biasLength`, then A and B in row-major order and the column bias. All extents are in 1 through 128. Values are integers between -1,000,000 and 1,000,000. The wrapper requires KA equal to KB and biasLength equal to N. Each valid record prints the baseline, tiled, and fused outputs on separate lines in row-major order. For example, to try the single-cell computation 3 times 4 plus 5:

```sh
printf '1 1 1 1 1  3 4 5\n' | build/t2/run
```

All three lines are `17`. The binary is reused without recompilation across different valid records. See the [CPU transcript](evidence/cpu.log) for the two requested inputs sent to one process, 288 exact comparisons, and four rejected records per width. See the [lowering transcript](evidence/lowering.log) for the distinction between the MLIR LLVM dialect, emitted LLVM IR and native executable. The [width-two snapshot](evidence/width-2) contains the actual inspected text at each IR stage. The executable and object are rebuilt from source.

## Proofs and exercise solutions

The Lean library works over exact integers and finite lists. The exercise runner uses Python to check the generated native code. The data-level agreement is tested; the Lean proof does not formalize the emitter, MLIR/LLVM implementation or the x86-64 ABI.

| Claim | Lean declaration and assumptions | Executed solution |
| --- | --- | --- |
| 1. Two runtime matrices | [`exercise1_original`](lean/TensorCompiler.lean#L155), [`exercise1_changed`](lean/TensorCompiler.lean#L158), [`changed_contribution`](lean/TensorCompiler.lean#L115) use the two named matrices and the specified change from -1 to 0. | [`exercise1_two_runtime_inputs`](code/exercises.py#L57) checks both outputs from the same loaded binary. |
| 2. Shape and bounds | [`incompatible_rejected`](lean/TensorCompiler.lean#L100), [`exercise2_shape`](lean/TensorCompiler.lean#L161), [`valid_row_major_offset`](lean/TensorCompiler.lean#L105) assume a mismatched header or indices within a valid matrix shape, as appropriate. | [`exercise2_shape_guard`](code/exercises.py#L71) checks the four refusals and the diagnostic for each. |
| 3. Ordered tiling | [`exercise3_tail`](lean/TensorCompiler.lean#L163), [`visits_indices_in_order`](lean/TensorCompiler.lean#L28), [`every_chunk_bounded`](lean/TensorCompiler.lean#L32), [`clamp_contains_tile`](lean/TensorCompiler.lean#L111), [`fold_chunks`](lean/TensorCompiler.lean#L59), [`tiled_cell_preserves_dot`](lean/TensorCompiler.lean#L68) use the ordered reduction and positive width for the block-size result. The clamping lemma assumes an index below the clamped endpoint. | [`exercise3_tile_tails`](code/exercises.py#L84) checks 27 shapes and the boundary fixture. |
| 4. Bias epilogue | [`exercise4_example`](lean/TensorCompiler.lean#L165), [`bias_added_once`](lean/TensorCompiler.lean#L120), [`fusion_preserves_output`](lean/TensorCompiler.lean#L87), [`fused_preserves_baseline`](lean/TensorCompiler.lean#L91) apply to exact dot products and a per-column bias added once. | [`exercise4_bias_epilogue`](code/exercises.py#L101) checks both bias vectors and examines the generated allocation. |
| Signed 64-bit range | [`bounded_product`](lean/TensorCompiler.lean#L122), [`prefix_bound`](lean/TensorCompiler.lean#L127), [`cell_bound`](lean/TensorCompiler.lean#L142) assume the admitted coefficient magnitudes, product bounds and reduction length. | [`exercise3_tile_tails`](code/exercises.py#L84) includes a maximal positive reduction with length 128. |

## Rebuild the web edition and PDF

With the pinned Lean toolchain, Python, and Poppler installed, run:

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The PDF consumes the same elaborated document as the web export. The recorded build used the pinned Verso sources through a local checkout. The [edition receipt](evidence/editions.log) records format parity, page count and checksums. The compiled Lean audit uses only dependencies reported from Lean's foundations.

## References

- [MLIR Toy chapter 5](https://mlir.llvm.org/docs/Tutorials/Toy/Ch-5/) and [chapter 6](https://mlir.llvm.org/docs/Tutorials/Toy/Ch-6/)
- [Linalg matmul](https://mlir.llvm.org/docs/Dialects/Linalg/#linalgmatmul-linalgmatmulop)
- [MLIR Bufferization](https://mlir.llvm.org/docs/Bufferization/)
- [Targeting LLVM IR](https://mlir.llvm.org/docs/TargetLLVMIR/)
- [LLVM 19.1.7](https://github.com/llvm/llvm-project/releases/tag/llvmorg-19.1.7)
