# 32U · Intel OpenCL experiment

The available Intel UHD GPU ran an independent port of the two algorithms in the [reviewed CUDA source](https://github.com/AItoBit/programming-ai-cryptography-books/blob/462b16d08fe08af6725a6a7b62a31e15b2e5330c/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/code/tiled.cu). Results here describe the OpenCL port. The CUDA execution and the three NVIDIA Compute Sanitizer reports still require a compatible NVIDIA device.

## Measurements

[Driver record](evidence/environment.log) · [Host](evidence/host.txt) · [Compiler](evidence/compiler.log) · [Build command](evidence/build-command.txt) · [Build log](evidence/compile.log)

Intel UHD Graphics with 32 compute units, driver 32.0.101.7076, OpenCL 3.0 NEO, OpenCL C 1.2, 64 KiB of local storage and unified host memory ran the kernels on Windows 11 Home. The driver reported a profiling resolution of 52 ns. Clang 23.1.8 built the C++17 host. The OpenCL implementation selected its target from device 0. There is no CPU fallback. The host used an Intel Core i3-N305, 8 GiB RAM and default clocks on a shared desktop.

For the 513 × 257 times 257 × 385 benchmark, the work-group is 16 × 16. Each entry is the duration of 20 consecutive launches divided by 20, in milliseconds. The in-order profiling queue records the first kernel start through the last kernel end, including any gaps between them. These times exclude OpenCL compilation, host work before the first start, uploads, output reset, download, validation and cleanup.

| Kernel | Minimum | Median | Maximum | Logical input reads per product |
| --- | ---: | ---: | ---: | ---: |
| Direct | 4.237716 | 4.554328 | 4.800680 | 101,517,570 |
| Tiled | 1.984576 | 2.049497 | 2.155948 | 6,561,210 |

The ratio of medians was **2.222** in favor of the tiled port. The tiled batch took less time in each of the seven pairs. Logical reads count valid input element loads in the source algorithm. Caching, coalescing and compiler transformations can change physical traffic. No physical memory traffic counters were collected. These seven pairs belong to one session.

## Checks in order

1. Compile the host, enumerate GPU devices, record the selected GPU and build the OpenCL C programs. The [correctness record](evidence/correctness.log) includes the device build flags for both widths. Every failed stage exits before the next stage. Existing output directories are refused.
2. Compare each output element with the C++ triple loop using the original flat inputs `A[i] = i % 11 - 5` and `B[j] = 3 - j % 7`. The largest absolute accumulation bound is 15 × 257 = 3,855, so signed 32-bit arithmetic is sufficient. Use width 2 for (2, 3, 2), and 16 for (1, 1, 1), (16, 16, 16), (17, 19, 21), (35, 7, 2) and the benchmark. Each kernel passed the first five shapes, 688 output cells per kernel, and the 197,505 benchmark cells. A sentinel fills the output before checking.
3. Rebuild with `AUDIT=1` and rerun all six shapes. The [bounds log](evidence/bounds.log) checks access ranges in the instrumented helpers, 64 integer guard entries before and after each matrix, unchanged inputs and analytical read counts. The [barrier log](evidence/barriers.log) checks a per-lane count of completed barrier sites. Every tiled lane, including padded lanes, must record twice the number of inner phases. The [writer log](evidence/writers.log) checks one atomic diagnostic hit per output and zero stores by padded lanes. A host model separately enumerates the shared tile indices and corresponding producers for each width. For (17, 19, 21) all 1,024 tiled lanes recorded four barrier sites each and 357 cells were written.
4. The [diagnostic build](evidence/diagnostics.log) provides observations for these shapes and helpers. Guard values can miss reads and writes that bypass the guarded area. Counts alone cannot establish the absence of divergent synchronization or memory races. The host model assumes the local access pattern in the source. Instrumentation can alter scheduling. Neither a general race detector nor NVIDIA Compute Sanitizer ran in this supplemental test.
5. Return to `AUDIT=0`. Verify the benchmark geometry again, then warm up each kernel five times, checking every warm-up result. Run seven pairs, starting with direct in even-numbered pairs and tiled in odd-numbered pairs, indexed from zero. Each batch uses the same input and output buffers. Check the final output of each batch after its last event. Intermediate writes are overwritten, so a transient error on an earlier launch could escape. See [280 event records](evidence/events.csv), [14 per-launch averages](evidence/benchmark.log) and [summary](evidence/summary.log).

## Replay on any host

Use Python 3.10+ in this directory. The first command verifies the archive, event chronology, batch order and times, and compares the complete summary with a fresh result. The second applies the original Chapter 4 parser directly.

```sh
python review.py evidence
python ../timing.py evidence/benchmark.log
```

[Acquisition hashes](evidence/ACQUISITION-SHA256) record the exact sources and logs at measurement time. The [distribution hashes](evidence/SHA256SUMS) additionally cover that manifest and update only the analysis script digest. The post-run change to `review.py` accepts Git's LF or CRLF text normalization when checking a recorded digest. The kernel, executable inputs, measurement harness, raw timings and reported statistics are unchanged.

## Run on a GPU

On Linux with a C++17 compiler, OpenCL headers, ICD loader and compatible GPU driver, run the following. Add `--check-only` to stop before timing.

```sh
python3 validate_opencl.py new-run --device 0 --conditions "Record the actual host, RAM, clocks and workload"
python3 review.py new-run
```

On Windows with x86-64 LLVM-MinGW, Git, Python and an OpenCL GPU driver, use PowerShell from this directory. The original run used LLVM-MinGW 20261215 and the [Khronos headers v2025.07.22](https://github.com/KhronosGroup/OpenCL-Headers/tree/8a97ebc88daa3495d6f57ec10bb515224400186f).

```powershell
git clone --depth 1 --branch v2025.07.22 https://github.com/KhronosGroup/OpenCL-Headers.git headers
python validate_opencl.py new-run --headers headers --device 0 --conditions "Record actual host and workload"
python review.py new-run
```

The Windows runner uses `llvm-dlltool` to create an import library for the OpenCL.dll functions in [matmul.cpp](matmul.cpp). The runner works in a disposable build directory and preserves logs in the new results folder. Build paths and compilers can change the binary digest. Repeat the correctness and diagnostic checks on the target hardware before interpreting its times.
