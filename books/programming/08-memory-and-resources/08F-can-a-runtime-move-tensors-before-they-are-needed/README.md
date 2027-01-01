# Can a Runtime Move Tensors Before They Are Needed?

**Draft. CUDA execution, device correctness, and hardware comparisons remain pending.** This volume follows the C++ and CUDA project on page 12 of the catalog. Python supplies a second simulator and Lean 4 formalizes the abstract policy.

- [PDF](pdf/08F.pdf), [HTML](verso/08F.html) and [Verso manuscript](verso/Book.lean).
- [C++ replay](code/simulate.cpp), [CUDA experiment](code/prefetch.cu) and [independent Python schedule oracle](code/verify_simulation.py).
- [Simulated request rows](data/simulation.csv), [simulation totals](data/simulation-summary.csv), [compiler and runtime evidence](evidence/runtime.log), and [device probe](evidence/device.log).
- [Lean proofs and exercises](lean/Prefetch.lean), [axiom audit](evidence/lean.log) and [format verification](evidence/editions.log).

## Reproduce

Run on Linux with GNU C++ 13, Python 3.12, Lean 4.19.0 and the pinned Verso dependencies.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

The host command compares all 384 detailed C++ records against an independent absolute-time reference. A negative input check runs before the comparisons. The workloads include a stationary alternating pattern, changing predictions and a sequential scan. The time units in the simulation are analytical and have no physical conversion factor.

For an authorized Linux NVIDIA GPU, choose its native target and archive the output of the following from the volume root. Retain a meta record with GPU name, UUID, driver, host, CPU, target and executable hash. Select the physical device before building or profiling.

```sh
nvidia-smi
nvcc --version
nvcc -std=c++17 -ccbin g++-13 -arch=sm_80 -O2 code/prefetch.cu -o ./prefetch-gpu
compute-sanitizer --tool memcheck ./prefetch-gpu smoke
./prefetch-gpu > device.csv 2> device.log
```

The default full run warms both schedules, alternates policy order and records seven paired repetitions per workload. Require exit zero, matching integer results at every output element and aligned trace accounting against the C++ model. An exit status of 77 identifies an incompatible or absent CUDA device. The resource needed to close the draft is an authorized CUDA-capable host where the full campaign and CUDA memory diagnostics can run. Keep the measured raw samples and report the median and range of the paired differences for each workload.
