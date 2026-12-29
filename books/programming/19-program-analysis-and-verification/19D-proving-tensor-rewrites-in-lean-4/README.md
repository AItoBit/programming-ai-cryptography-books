# 19D · Proving Tensor Rewrites in Lean 4

Prove that positive-width tiling preserves an exact finite reduction, including a short final tile. Connect the proof to a checked evaluator and use two counterexamples to show where different rewrite proposals fail.

[Read online](https://aitobit.github.io/programming-ai-cryptography-books/books/programming/19-program-analysis-and-verification/19D-proving-tensor-rewrites-in-lean-4/verso/19D.html) · [PDF](pdf/19D.pdf) · [Verso](verso) · [Python code](code) · [Lean 4](lean) · [Fixtures](data/examples.json) · [Evidence](evidence)

## Scope and versions

The 19D entry on page 23 of *Programming_AI_Cryptography_2026(1).pdf* calls for proving exact finite-sum tiling with a short last tile and exhibiting a floating-point reassociation counterexample. Both the PDF and `languages.json` specify Lean 4 and Python.

| Component | Tested version | Source |
| --- | --- | --- |
| Lean 4 library, audit and executable | 4.19.0, commit `6caaee842e94`, Lean core only | [Definitions and proofs](lean/TensorRewrites.lean), [CLI](lean/Main.lean), [axiom audit](lean/Audit.lean) |
| Python oracle, model and exercises | CPython 3.12.16, standard library | [Implementation](code/rewrites.py), [solutions](code/exercises.py), [tests](code/test_rewrites.py) |
| Verso | 4.19.0-patch1, commit `1cd32e2f2a8d4bf66b53ded8f61ff33916553f0c` | [Book](verso/Book.lean) and [manifest](verso/lake-manifest.json) |
| PDF and format check | ReportLab 4.4.10, lxml 6.1.1, Poppler 26.05.0 | [PDF builder](pdf/build.py), [format checker](pdf/check_formats.py) |

12M supplies the previously published exact matrix-cell motivation. Its [original proof and technique](https://github.com/AItoBit/programming-ai-cryptography-books/blob/b0cbda3408ad41a8a50b3d7d2e3b0c27468827fc/books/programming/12-language-implementation/12M-a-tensor-compiler-with-mlir-and-llvm/lean/TensorCompiler.lean) establish the ordered fold and single bias epilogue at the mathematical level. The formulation here extends those ideas with tile size, arbitrary carry, checked rule admission and negative witnesses. The 12M compiler and CPU evidence remain in that volume.

## Execute the solutions

Run these commands from the volume directory. The tests depend on the compiled Lean CLI. Set `REWRITE_CHECK` to an explicit executable path when using a separate build directory.

```sh
(cd lean && lake build)
python -B code/exercises.py
python -B -m unittest discover -s code -v
lean/.lake/build/bin/rewritecheck tile 2 5 3 8 -2 9 1
lean/.lake/build/bin/rewritecheck check integer repeat-bias 2
lean/.lake/build/bin/rewritecheck fp 16777216 1 -16777216
```

The integer checker admits `tile` only with a positive width. The `check` command accepts a domain, rule name and width and reports admission without evaluating a candidate. The `fp` subcommand implements a narrow integer-to-binary32 rounding model independently of Python's serialization-based evaluation. It returns `outside model` when an operand or intermediate is beyond magnitude 2^25. The negative bias expression is isolated in a worked witness and has no path through either checked evaluator.

The five test methods cover all four exercises, 168 partition-size cases, 35 exact integer cases compared with the compiled Lean executable, 18 admission combinations, and 30 binary32 boundary combinations. The exact counterexamples produce 16 versus 21 for misplaced bias and 0 versus 1 for binary32 reassociation. See [runnable evidence](evidence/execution.log).

## Claim-to-proof map

| Claim | Lean declarations and conditions | Executed solution |
| --- | --- | --- |
| 1. Short final tile | [`flatten_tiles`](lean/TensorRewrites.lean#L11), [`valid_tile_lengths`](lean/TensorRewrites.lean#L22), [`nonfinal_tiles_full`](lean/TensorRewrites.lean#L44), [`no_unvisited_index`](lean/TensorRewrites.lean#L69), [`exercise1_tail`](lean/TensorRewrites.lean#L99), [`exercise1_total`](lean/TensorRewrites.lean#L102) cover ordered coverage, positive width and sufficient fuel where needed, plus the concrete example. | [`short_final_tile`](code/exercises.py#L11) checks the partition and biased sum. |
| 2. Accumulator at block boundaries | [`carry_flatten`](lean/TensorRewrites.lean#L78), [`tiled_preserves_integer_sum`](lean/TensorRewrites.lean#L91), [`exercise2_carry`](lean/TensorRewrites.lean#L104) quantify over an arbitrary initial carry over exact integers. | [`carry_with_initial`](code/exercises.py#L21) compares the carried fold with a scalar sum from seven. |
| 3. Invalid bias rewrite | [`tiled_preserves_epilogue`](lean/TensorRewrites.lean#L95), [`repeated_bias_difference`](lean/TensorRewrites.lean#L134), [`exercise3_counterexample`](lean/TensorRewrites.lean#L139), [`repeat_bias_unsound`](lean/TensorRewrites.lean#L175), [`exercise3_reject`](lean/TensorRewrites.lean#L172) give the exact-integer difference and prove rejection of the proposed rule. | [`repeated_bias_counterexample`](code/exercises.py#L28) checks the diagnostic and rejection. |
| 4. Binary32 reassociation | [`exact_small_magnitude`](lean/TensorRewrites.lean#L192), [`ties_even_neighbour`](lean/TensorRewrites.lean#L197), [`exercise4_left_intermediate`](lean/TensorRewrites.lean#L219), [`exercise4_right_intermediate`](lean/TensorRewrites.lean#L221), [`exercise4_binary32`](lean/TensorRewrites.lean#L223), [`exercise4_reject`](lean/TensorRewrites.lean#L225) cover integer arguments inside the supported magnitude, with ties to even. | [`float_reassociation`](code/exercises.py#L40) checks both roundings through Python packing. |
| Accepted rule contract | [`admitted_bounds`](lean/TensorRewrites.lean#L162), [`admitted_preserves_baseline`](lean/TensorRewrites.lean#L167) start from successful admission and recover the domain, rule and positive width or the equal baseline result. | [Guard and bounded cross-checks](code/test_rewrites.py). |

The proofs concern exact finite lists and the stated bounded integer model of binary32 rounding. The Python checks provide finite implementation correspondence. They do not certify the runtime, a general IEEE 754 implementation, MLIR matching or LLVM transformations. The instructions in the references explain the context for future integration. No GPU execution or timing is claimed.

## Rebuild PDF and HTML

Install the toolchain specified by `verso/lean-toolchain` and have Poppler on the path. The recorded build used the pinned Verso sources through a local dependency checkout. Both formats consume the same elaborated content.

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

## References

- [MLIR Pattern Rewriter](https://mlir.llvm.org/docs/PatternRewriter/)
- [LLVM Language Reference, fast-math flags](https://llvm.org/docs/LangRef.html#fast-math-flags)
- [Python 3.12 struct format characters](https://docs.python.org/3.12/library/struct.html#format-characters)
