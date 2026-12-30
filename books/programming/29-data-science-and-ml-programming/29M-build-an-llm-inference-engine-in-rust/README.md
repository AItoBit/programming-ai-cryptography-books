# 29M · Build an LLM Inference Engine in Rust

**Draft pending device execution.** The Rust and Python execution evidence is for CPU. CUDA compilation produced host and device code, but its fixture could not launch here. The 29M curriculum entry on page 33 and `languages.json` specify Rust, Python and CUDA.

## Deliverables and versions

| Part | Version | Source and evidence |
| --- | --- | --- |
| Single-head decoder, paged cache and token-boundary admission | Rust 1.85.1, standard library, Cargo lockfile | [Engine and unit tests](code/rust/src/main.rs), [Cargo project](code/rust) |
| Dense oracle, fixtures and timing driver | CPython 3.12.16, standard library | [Reference](code/reference.py), [inputs](data/requests.txt), [CPU evidence](evidence/cpu.log) |
| Paged attention correctness companion | NVCC 12.8.93, native images for SM80 and SM90 | [Kernel](code/cuda/paged_attention.cu), [build](code/cuda/build.sh), [fixture](data/cuda-fixture.txt), [CUDA evidence](evidence/cuda.log) |
| Mathematical routing and scheduling model | Lean 4.19.0, core libraries | [Source](lean/Inference.lean), [axiom audit](lean/Audit.lean) |
| Editorial source | Verso 4.19.0-patch1, commit `1cd32e2f2a8d4bf66b53ded8f61ff33916553f0c` | [Book](verso/Book.lean), [locked project](verso) |

No training or external corpus is required. The toy weights and text-like mixed requests are constructed solely for this laboratory. The reference and engine use double precision. The attention companion consumes the same page convention and an independent numeric fixture. It is a small correctness kernel rather than a complete CUDA backend.

## Reproduce the CPU results

Use Rust 1.85.1 and Python 3.12. Run from this volume directory.

```sh
cargo test --locked --offline --manifest-path code/rust/Cargo.toml
cargo build --release --locked --offline --manifest-path code/rust/Cargo.toml
python -B code/reference.py code/rust/target/release/tiny-decode data/requests.txt \
  --samples /tmp/29m-cpu-samples.csv --cuda-fixture /tmp/29m-cuda-fixture.txt
(cd lean && lake build)
```

The engine accepts lines containing request ID, positive generation budget and a nonempty space-separated prompt of IDs 0 through 7, with at most 128 combined prompt and requested tokens. It prints the peak allocated page count and then each output's request, logical tick, token and eight logits. Negative cases include invalid or duplicate inputs and a too-small pool. The oracle uses an independent dense prefix computation. All 2,472 checked logits were within an absolute tolerance of 1e-10, with a maximum discrepancy of 2.22e-16. The oracle also checks the selected token and aggregate schedule bounds. The three Rust tests cover physical page interleaving and reclamation, the refill trace, and invalid input.

The [31 raw CPU samples](data/cpu-samples.csv) record total engine duration for 54 generated tokens per sample on the recorded host. Timing excludes the Python test, console, CUDA and process startup. It includes prefill, allocation, scheduling and construction of the result trace. The median and range are in the log. The repetitions share a process and do not establish percentiles across independent requests or hardware.

## Pending device check

On an authorized machine with a compatible NVIDIA GPU and driver:

```sh
bash code/cuda/build.sh /tmp/29m-attention
/tmp/29m-attention < data/cuda-fixture.txt
```

The program should report the maximum absolute difference across four output components and exit zero if it is within 1e-10. Keep the exact device, toolkit and driver versions with the output. The offline Linux build used an unmodified CUDA toolkit with older glibc development headers selected through `CUDA_HOST_HEADERS`. Its initialization probe failed before the kernel could run. The CPU comparison does not certify device execution.

## Claim-to-proof map

| Claim | Declaration | Scope |
| --- | --- | --- |
| Page decomposition is unambiguous | [`reconstruct`](lean/Inference.lean#L8), [`distinct_cells`](lean/Inference.lean#L13), [`offset_lt`](lean/Inference.lean#L11) | Natural-number positions, with positive width for the offset bound. |
| Logical reads preserve a dense reference | [`address_exists`](lean/Inference.lean#L24), [`lookup_preserves_order`](lean/Inference.lean#L34) | The table lookup is in range, and every live translated position has the reference contents. |
| Worked page-crossing example | [`exercise_page_crossing`](lean/Inference.lean#L28), [`exercise_cache_value`](lean/Inference.lean#L42) | Physical page order 2, 0 and logical length three. |
| One step reduces unfinished work | [`progress`](lean/Inference.lean#L49), [`survivors_fit`](lean/Inference.lean#L62), [`exercise_refill`](lean/Inference.lean#L65), [`exercise_one_token`](lean/Inference.lean#L67) | Positive live token budgets and the model of one update per active request. |
| A tied maximum chooses the first ID in the fixture | [`exercise_first_tie`](lean/Inference.lean#L73) | The explicit four-element integer example. |

The abstract Lean model does not certify floating-point arithmetic, the Rust allocation/error paths, or the CUDA runtime. The executable tests and device fixture address distinct implementation checks.

## Rebuild the editions

With the toolchain in `verso/lean-toolchain` and Poppler available:

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

## Research sources

- Kwon et al., *Efficient Memory Management for Large Language Model Serving with PagedAttention*, SOSP 2023. [Paper](https://arxiv.org/abs/2309.06180)
- Yu et al., *Orca: A Distributed Serving System for Transformer-Based Generative Models*, OSDI 2022. [Paper and archival record](https://www.usenix.org/conference/osdi22/presentation/yu)
