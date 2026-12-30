# 20P · Do GPU Optimizations Travel?

**Draft. Two-generation GPU measurements remain pending.** CUDA and Triton compiled offline for Ampere SM80 and Hopper SM90. CPU geometry tests, the R fixture analysis and the Lean proof audit passed. No rank reversal or transfer-cost result has been measured on a GPU.

## Curriculum and deliverables

Page 24 of *Programming_AI_Cryptography_2026(1).pdf* asks for a fixed tuning budget on two GPU generations, ranking reversal frequencies, and transfer gaps versus local tuning. The PDF and `languages.json` specify CUDA, Triton and R. Python simulation and Lean 4 auditing are additional validation.

| Component | Version and observed evidence | Source |
| --- | --- | --- |
| CUDA C++ | NVCC 12.8.93, GNU C++ 14.2.0, unmodified CUDA toolkit. Host compilation used Debian 12 glibc 2.36 development headers. The driver probe failed before a GPU launch. | [Source](code/cuda_bench.cu), [kernel](code/kernel.cuh), [build](code/build_cuda.sh), [log](evidence/cuda-offline.log) |
| Triton | 3.3.1, CPython 3.12.16. Compiled 36 cubins for SM80 and SM90. PyTorch 2.7.1+cu128 is the pinned launcher dependency for the pending GPU runs. | [Kernel](code/triton_kernel.py), [collector](code/triton_bench.py), [offline compilation](code/offline_triton.py), [log](evidence/triton-offline.log) |
| R | Base R 4.5.0. Six exercises with synthetic cases, four-trace identity checks and 5,904 exhaustive decision checks passed. | [Analyzer](code/analyze.R), [decision](code/decision.R), [threshold tests](code/test_decision.R), [results](evidence/decision.log), [solutions and tests](code/test_analysis.R), [fixture generator](data/make_fixture.R), [log](evidence/r-synthetic.log) |
| Triton interpreter | Triton 3.3.1, PyTorch 2.7.1+cpu, NumPy 2.3.5. The same Triton kernel source produced exact row sums and preserved output guards in 21 shape/block pairs on the CPU. Warp scheduling and timing are outside that execution. | [Interpreter check](code/check_triton_interpreter.py), [log](evidence/triton-interpreter.log) |
| CPU simulation | CPython 3.12.16. Checked unique coverage, masked tails and exact sums using the two abstract schedules. No CPU or GPU timings collected. | [Simulation](code/check_geometry.py), [log](evidence/cpu-simulation.log) |
| Lean 4 | 4.19.0, commit `6caaee842e94`. Core distribution only. | [Library](lean/Portability.lean), [audit](lean/Audit.lean), [log](evidence/lean.log) |
| Editions | Verso 4.19.0-patch1, commit `1cd32e2f2a8d4bf66b53ded8f61ff33916553f0c`, ReportLab 4.4.10, Poppler 25.03.0. | [HTML draft](verso/20P.html), [PDF draft](pdf/20P.pdf), [Verso project](verso), [format receipt](evidence/editions.log) |

## Complete the real device runs

The planned pairing is A100/SM80 and H100/SM90, or two compatible devices from distinct generations. Use two already authorized GPU systems. Check the device assignments, driver and the thermal, clock and power policies. Preserve the original metadata and traces. Run the same toolchain across both devices for each backend.

Build and run from this directory on each GPU host. Select the physical GPU by its full UUID from `nvidia-smi -L`. Give each device capture a unique run ID. The capture script sets CUDA visibility, saves metadata before and after, and checks both traces before moving the bundle to the named output directory. If collection or validation fails, the partial directory remains available for diagnosis.

```sh
bash code/build_cuda.sh build/cuda_bench
python -m pip install 'torch==2.7.1+cu128' --index-url https://download.pytorch.org/whl/cu128
python -m pip install 'triton==3.3.1'
nvidia-smi -L
# Set run_id and gpu_uuid for this host before executing the next command.
python -B code/collect_run.py data/raw "$run_id" "$gpu_uuid" build/cuda_bench
(cd "data/raw/$run_id" && sha256sum -c SHA256SUMS)
```

The build script accepts `NVCC` for a pinned executable and optionally `CUDA_HOST_HEADERS` for a compatible host header tree. Its default build produces the SM80/SM90 images. Use the same supported toolchain and archival configuration before comparing generations. Each collector checks every candidate against an exact reference before timing. The analyzer requires six configurations, three shapes, five tuning rounds and nine confirmation rounds. There are 252 event averages per device per backend, with 20 launches per average. Incomplete traces are refused. Report system differences and inspect sample distributions before interpreting near ties.

Use the joint analyzer to confirm that both backends measured the same two devices and run IDs. It checks each device name, architecture, UUID, driver and run ID across the two collectors. Keep backend results separate within the output. For completed run IDs `ampere-01` and `hopper-01`:

```sh
Rscript code/analyze_study.R data/raw/ampere-01/cuda.csv data/raw/hopper-01/cuda.csv \
  data/raw/ampere-01/triton.csv data/raw/hopper-01/triton.csv > data/study-summary.csv
```

Report counts for all, comparable and reversed pairs by shape, and the confirmation medians for the cross-device and local choices. Publish the separate backend results and the raw data including software, GPU, driver and run identities. Confirmation measures the tuning winners without selecting on the reported confirmation medians. The two-percent exclusion is a declared descriptive rule. A relative transfer cost below one can occur with independent tuning and confirmation samples.

## Reproduce the checked draft

```sh
(cd lean && lake build)
python -B -m unittest discover -s code -p check_geometry.py -v
Rscript code/test_analysis.R
Rscript code/test_study.R
Rscript code/decision.R
Rscript code/test_decision.R
python -B -m unittest discover -s code -p test_capture.py -v
Rscript data/make_fixture.R build/synthetic
Rscript code/analyze.R --fixture build/synthetic/source.csv build/synthetic/target.csv
python -B code/offline_triton.py build/cubin
```

Run the interpreter check in a separate CPU Python environment:

```sh
python -m pip install 'torch==2.7.1+cpu' --index-url https://download.pytorch.org/whl/cpu
python -m pip install 'numpy==2.3.5' 'triton==3.3.1'
TRITON_INTERPRET=1 python -B code/check_triton_interpreter.py
```

The file names and mode column distinguish the synthetic fixture from measured data. The default R analysis refuses it. The cubin files produced by the offline compiler provide no device execution result or performance inference. The documented CPU simulation establishes only properties of its selected indexing traces.

## Claim-to-proof map

| Claim | Declaration | Hypotheses |
| --- | --- | --- |
| 1. Fixed budget | [`exercise1_budget`](lean/Portability.lean#L7) | Three shapes, six configuration labels, five tuning and nine confirmation repetitions. |
| Schedule and masks | [`reconstruct`](lean/Portability.lean#L14), [`unique_chunk_slot`](lean/Portability.lean#L21), [`cuda_lane_unroll`](lean/Portability.lean#L29), [`cuda_unroll_in_range`](lean/Portability.lean#L34) | Positive stride, positive lane and unroll dimensions, with slot below the stride for uniqueness. |
| Exact finite reduction | [`exactSum_blocks`](lean/Portability.lean#L61), [`exactSum_permutation`](lean/Portability.lean#L53), [`fixture_bound`](lean/Portability.lean#L41) | The abstract schedule is a partition or permutation and its input is the declared integral fixture. No CUDA ABI or Triton compiler proof is inferred. |
| 2. Near ties | [`exercise2_near_tie`](lean/Portability.lean#L95), [`reversal_count_le`](lean/Portability.lean#L81), [`symmetric_pair`](lean/Portability.lean#L90) | Nonnegative integer-scaled times and the declared two-percent near-tie rule, or a list of optional pair decisions for counting. |
| 3. Full synthetic reversal | [`exercise3_fixture`](lean/Portability.lean#L107) | The named six artificial median pairs; this says nothing about a GPU. |
| 4. Lower held-out transfer time | [`gap_negative_iff`](lean/Portability.lean#L112), [`exercise4_negative_holdout`](lean/Portability.lean#L117) | The signed difference of positive observed or artificial times; the solution uses artificial time integers 800 and 1004. |
| Paired experiment identity | [`pairedDevices_spec`](lean/Portability.lean#L132), [`wrong_device_pair_rejected`](lean/Portability.lean#L137) | Abstract source and target records; matching metadata is required and does not establish the authenticity of a trace. |
| 5. Stable leader | [`exercise5_stable`](lean/Portability.lean) | Six synthetic pairs, ten reversals, identical leader on both devices. |
| 6. Swapped leaders | [`exercise6_swap`](lean/Portability.lean) | Six synthetic pairs, one reversal, search cost 100 ticks. |
| First strictly cheaper launch | [`noSaving`, `win_iff`, `firstWin_spec`](lean/Portability.lean) | Constant natural-number launch times, sequential work, nonnegative extra cost. The API in R additionally limits input values for exact binary64 products. |

The deployment examples use a hypothetical search charge. The event traces omit setup and cannot estimate that charge. Measure it separately before applying the decision rule. The CSV reader preserves labels such as `001` and `1` as distinct run IDs.

## Rebuild the editions

The recorded build used the pinned Verso sources through a local checkout. Both editions use the same elaborated content. Install the toolchain specified in `verso/lean-toolchain` and have Poppler on the path.

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

## Publication gate

Both collectors still need real execution and reference validation on the two target generations. There are no real measurement CSVs in this draft. Archive the four completed GPU traces, run the paired R analysis, report the measured counts and costs, and rebuild the editions before changing the catalog to Published.
