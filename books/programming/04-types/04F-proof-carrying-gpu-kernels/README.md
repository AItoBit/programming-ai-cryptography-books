# 04F · Proof-Carrying GPU Kernels

[Read the PDF](pdf/04F.pdf) · [Single-page Verso edition](verso/04F.html) · [Book source](verso/Book.lean) · [Proof library](lean/) · [Experiments](code/)

This research lab implements the project on page 8 of the 2026 catalog. The policy checks an 8 by 16 tiled copy of a nonempty dense row-major float matrix. It accepts a launch descriptor and establishes in-bounds accesses in a Lean model. A separate theorem constructs the owner of each logical cell. The six exercises have worked solutions in the book and checked counterparts below.

## Results and limitations

Of the twelve reserved shapes, four qualify for the unmasked implementation. All twelve qualify for the masked one. Across the four development and twelve reserved shapes, Lean checked 32 predicted decisions and 21 per-case access theorems. The CPU simulator checked 142,121 live writes on the reserved shapes. It detected four controlled mutations. Inputs were selected to probe boundaries, so the fractions describe only [this list](data/shapes.csv).

| Measured quantity | First run | Replication |
| --- | ---: | ---: |
| Median interpreted check including loop, ns | 2,825.10 | 3,066.24 |
| Range of batch means, ns | 2,732.25 to 3,244.25 | 2,661.71 to 9,992.38 |
| Median full proof file wall time, s | 10.935 | 2.267 |

Read the [decision batches](evidence/measure.log), [first summary](evidence/summary.log) and [full repeat](evidence/replication.log). The interpreter timed one warm-up and seven retained batches of 24,000 checks. File timings include process startup, imports and all development and reserved cases, with one warm-up and three retained samples. These are measurements from a shared x86-64 VM reporting an AMD EPYC 9V74. Core Lean files were cached in memory on the repeat. Storage and scheduling effects are uncontrolled. Elapsed times will vary.

No GPU was required for these checks. The experiment includes offline compilation without a device launch. Assume disjoint live allocations with the same layout, honest capacities, matching entry point and grid, a block of (16,8,1) and a grid of (gx,gy,1). The checker caps each grid axis at 65,535 and requires the minimal grid. The CPU trace caps dimensions at 4,096 for memory use. We trust the mapping to these exact arguments and the compiler, driver and hardware. Compiler output inspection alone cannot certify a binary.

## Reproduce from this directory

The light check needs CPython 3.12.16 and the standard library. The isolated fault experiments add GNU C++ 14.2.0. The full script runs on Linux with Bash, Lean 4.19.0, GNU C++ 14.2.0, LLVM/MLIR 19.1.7 and NVCC 12.8.93. Dependencies for rendering are separate.

```sh
python code/review.py
python code/test_faults.py
bash code/reproduce.sh --time-proofs
```

The first command reports the archived counts and first set of decision timings. The second must report four detections. The third uses a temporary directory, compares regenerated proof obligations, axiom reports and host counts with the archived data, and prints fresh timings. Omit the timing flag to skip repeated full file checks. The optional variables CXX, MLIR_OPT and NVCC select compiler executables. Our CUDA build supplied CUDA_HOST_HEADERS pointing at the Debian 12 glibc 2.36 development include directory with an x86_64-linux-gnu subdirectory. Omit it on a matching native installation.

| Language | Input and operation | Evidence |
| --- | --- | --- |
| Lean 4.19.0 | [Checker](lean/Bounds.lean), [guard model](lean/Correspondence.lean), [cases](lean/Certificates.lean), [timer](lean/Measure.lean) | [77 audited declarations](evidence/lean.log) including all generated theorems. Only standard propext and Quot.sound occur. |
| MLIR 19.1.7 | [GPU module](code/copy.mlir) passed canonicalization, common subexpression elimination and verification after each pass. | [Result](evidence/canonical.mlir) |
| CUDA 12.8.93 | [Two specializations](code/copy.cu) compiled to PTX and cubin for SM80. The MLIR example is a parallel implementation. | [PTX](evidence/copy.ptx) |
| C++17 | [Host oracle](code/trace.cpp) shares [coordinate code](code/copy.cuh) with CUDA. | [Counts](evidence/trace.csv) and [negative tests](evidence/faults.log) |
| Python 3.12.16 | [Generate](code/generate.py), [reconcile](code/review.py) and [mutate isolated copies](code/test_faults.py) | [Reproduction commands](code/reproduce.sh) |

### Proof map

In [Bounds](lean/Bounds.lean), an accepted descriptor and a live path imply the two element bounds via `axis_safe`, `offset_lt` and `access_safe`. The bound on the last byte relative to the base is `byte_bound`. For logical cells, `locate` and `coverage` give existence. The quotient and remainder lemma `owner` gives uniqueness on each axis. [Correspondence](lean/Correspondence.lean) uses `falls_through` and `guarded_store` to connect a modeled early return and legal thread coordinates with the access theorem.

| Exercise | Checked statements |
| --- | --- |
| 1. Corner tile | `exercise1_edge`, `exercise1_tail` |
| 2. Missing mask | `exercise2_no_mask`, `exercise2_any` |
| 3. Short buffer | `exercise3_short`, `exercise3_last` |
| 4. Extra block | `exercise4_extra`, `exercise4_idle` |
| 5. Incorrect connective | `exercise5_wrong_guard` |
| 6. Weighting by cells | `exercise6_charge` |

For a proof-only check, the Lean toolchain includes all imports. Run the following in a fresh checkout. The audit prints dependencies and exits on any unknown declaration.

```sh
(cd lean && lake build && lake env lean Audit.lean)
```

## Editions

Both editions use the same elaborated Verso tree. This release used Lean 4.19.0 and the pinned Verso v4.19.0-patch1 sources via a local checkout, invoking the interpreter on Main.lean. The [manifest](verso/lake-manifest.json) pins Verso and transitive dependencies. With the specified Lean toolchain installed and Poppler utilities available (25.03.0 here), rebuild from the volume directory.

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build Book && lake env lean --run Main.lean)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

The [edition audit](evidence/editions.log) records hashes and text coverage. The closing chapter of the book links to the primary paper and dialect and CUDA documentation.
