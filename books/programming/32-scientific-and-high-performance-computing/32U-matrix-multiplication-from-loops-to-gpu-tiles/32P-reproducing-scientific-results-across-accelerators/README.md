# 32P · Reproducing Scientific Results Across Accelerators

[Read the PDF](pdf/Accelerators.pdf) · [Download the standalone Verso edition](https://raw.githubusercontent.com/AItoBit/programming-ai-cryptography-books/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/32P-reproducing-scientific-results-across-accelerators/verso/Accelerators.html) · [Verso source](verso/Book.lean) · [Code](src/) · [Measured results](results/summary.csv)

One five-point stencil, one signed sum, three frozen fields. This study tests whether preserving the inputs and the sequence of additions is enough to preserve a small scientific signal.

**The answer depends on the accuracy test.** All 45 final output buffers matched the binary32 reference bit for bit. The balanced fixture still lost 25% of its signal. Re-adding the same rounded field in exact integer ticks recovered all 16,384 ticks. The [order experiment](results/orders.csv) attributes the loss to the reduction on this fixture.

**The comparison between physical accelerators remains pending.** Only one GPU was available, an Intel UHD Graphics device. CUDA C++ and HIP C++ were cross-compiled to device code and separate host objects. They have no runtime or numerical measurements here. The serial C++ and Fortran controls use the same CPU. There are no estimated device timings.

## Measured results

All times are milliseconds. Each median covers 105 complete operations in five process launches, including input copy, stencil, reduction, return of the full field and scalar, and synchronization. Total is the sum of those 105 intervals. Allocation, compilation, three warm-ups per launch, disk reads, output serialization and checking are excluded.

| Hardware and implementation | Input | Median ms | Total ms | Max cell error | Absolute sum error | Signal test |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| Intel UHD GPU (OpenCL) | Positive | 0.1778 | 27.0046 | 2.9802e-08 | 4.3020e-05 | Pass |
| Intel UHD GPU (OpenCL) | Mixed | 0.2820 | 40.9380 | 2.9802e-08 | 1.1817e-05 | Pass |
| Intel UHD GPU (OpenCL) | Balanced | 1.3376 | 138.1027 | 2.9802e-08 | 6.1035e-05 | Fail |
| i3-N305 (C++) | Positive | 0.0120 | 1.1597 | 2.9802e-08 | 4.3020e-05 | Pass |
| i3-N305 (C++) | Mixed | 0.2196 | 23.8187 | 2.9802e-08 | 1.1817e-05 | Pass |
| i3-N305 (C++) | Balanced | 1.0939 | 126.9709 | 2.9802e-08 | 6.1035e-05 | Fail |
| i3-N305 (Fortran) | Positive | 0.0060 | 0.6346 | 2.9802e-08 | 4.3020e-05 | Pass |
| i3-N305 (Fortran) | Mixed | 0.1199 | 12.6729 | 2.9802e-08 | 1.1817e-05 | Pass |
| i3-N305 (Fortran) | Balanced | 1.3633 | 166.9409 | 2.9802e-08 | 6.1035e-05 | Fail |

The maximum absolute cell error across all cases and implementations was `2.98023224e-8`. The local threshold is `2e-7`. The total absolute sum error divided by the input contribution mass must be at most `2e-6`. These tests passed. A separate 1% relative error test on the nonzero scientific signal failed on the balanced grid for every measured backend.

All runs used one Intel Core i3-N305 host with 8 GiB RAM on Windows 11 Home. The GPU uses unified memory, the Intel OpenCL 3.0 NEO driver 32.0.101.7076 and OpenCL C 1.2. No affinity or clock policy was forced. The [GPU](results/opencl/environment.json), [C++](results/cpu/environment.json) and [Fortran](results/fortran/environment.json) environment records contain compiler versions and flags. In each directory, `times.csv` has all timed intervals and `checks.csv` has the final check from each launch.

## Reproduce the study

From the study directory, use Python 3.12.14 with NumPy 2.3.5 to replay the audit. The scalar audit and exercises use only the standard library.

```sh
python -m pip install numpy==2.3.5
python scripts/reference.py
python scripts/order_test.py
python scripts/audit.py results/opencl results/cpu results/fortran --out replay.csv
python scripts/exercises.py
```

Use the [provided inputs](data/manifest.json) without conversion. The generator is exact and refuses to replace frozen files. The executable reads little-endian row-major binary32 values. It emits the entire stencil in the same format, then one binary32 scalar. For missing neighbors use zero. Set `a = north + south`, `b = west + east` and `y = 0.5 * center + 0.125 * (a + b)`. Reduce consecutive 256-element groups padded with zeros in strides 128, 64, 32, 16, 8, 4, 2 and 1. A lane below the stride adds its partner at that offset. Repeat on ordered block totals.

### CUDA C++ and HIP C++

Use [the GPU build record](BUILD-GPU.md) for the checked targets and cross-compilation details. Pick the matching toolkit and architecture for the installed device. These are examples of native builds.

```sh
nvcc -std=c++17 -O3 -arch=sm_80 --fmad=false --ftz=false src/main.cpp src/cuda.cu -o bench-cuda
hipcc -std=c++17 -O3 -fno-fast-math -ffp-contract=off --offload-arch=gfx90a src/main.cpp src/hip.cpp -o bench-hip
```

The two ports share [the kernel definitions](src/gpu_common.hpp). To run on a physical NVIDIA GPU, supply the actual host and compiler details in place of the examples. On an AMD GPU change the executable, backend to `hip`, flags, host record and output directory.

```sh
python scripts/test_backend.py ./bench-cuda --device 0
python scripts/measure.py --exe ./bench-cuda --backend cuda --device 0 \
  --flags "nvcc -std=c++17 -O3 -arch=sm_80 --fmad=false --ftz=false" \
  --host "Record CPU, RAM, GPU, driver package, clocks and host load" --out node-a
```

Use a new directory for every series. Keep the input and source hashes unchanged. Confirm that the devices are physically distinct. Audit the returned directories together using `python scripts/audit.py node-a node-b --out pair.csv`. Preserve failing buffers when debugging a mismatch. A buffer can meet the numerical budget and still violate the promised bitwise ordering. The signal test is reported separately, so the expected balanced-case failure does not prevent analysis.

### Fortran and C++ CPU controls

```sh
gfortran -O3 -std=f2008 -fno-fast-math -ffp-contract=off -c src/fortran.f90 -o fortran.o
g++ -O3 -std=c++17 -fno-fast-math -ffp-contract=off src/main.cpp fortran.o -lgfortran -lquadmath -o bench-fortran
clang++ -O3 -std=c++17 -fno-fast-math -ffp-contract=off src/main.cpp src/cpu.cpp -o bench-cpu
```

Use the same test and measurement scripts with `--backend fortran` or `--backend cpu` and device 0. The recorded gfortran and g++ build used the MSYS2 UCRT64 toolchain 16.2.0 and static linking. Clang was version 23.1.8. The Fortran control uses a padded array with the column dimension first. The C++ control branches at the boundary. These differences preclude a general conclusion about the two languages.

### Intel GPU via OpenCL

[OpenCL build instructions](BUILD-OPENCL.md) give the Windows and Linux commands. Use `--backend opencl`. The program explicitly selects a GPU and rejects an unavailable index. The measured Intel GPU and each CPU control passed all six edge grids and rejected truncated input.

## Publication

The [Verso build guide](verso/README.md) describes the pinned toolchain and PDF renderer. The [book](verso/Book.lean) includes the error analysis, implementation constraints, worked exercises, research references and a protocol for the second accelerator.
