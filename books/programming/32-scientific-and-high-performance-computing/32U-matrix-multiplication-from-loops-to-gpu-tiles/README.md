# Matrix Multiplication from Loops to GPU Tiles

[Read the English PDF](pdf/32U-Series.pdf) · [Download the standalone Verso HTML](https://raw.githubusercontent.com/AItoBit/programming-ai-cryptography-books/main/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles/verso/Series32/32U-Series.html) · [Verso source](verso/Series32/Book.lean) · [Lean proofs and executable](lean/) · [Exact code and measurements](https://github.com/AItoBit/programming-ai-cryptography-books/tree/b959b105362cde1a95af9cc898acd37e8198a2e3/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles)

Start with a missing term in a dot product. Follow the same operation through Python, contiguous C++17 storage, a simulated work group and two GPU kernels. The book works through **all 15 exercises** from the [five-chapter draft](https://github.com/AItoBit/programming-ai-cryptography-books/tree/462b16d08fe08af6725a6a7b62a31e15b2e5330c/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles). Four companion studies ask what changes when we split a grid, lower precision, change devices or send fewer messages.

On Intel UHD Graphics the direct OpenCL kernel took **4.554 ms** per product and the tiled port took **2.049 ms** by median batch time, a ratio of **2.222**. Both agreed with the CPU on five required shapes and the larger benchmark. The [raw events](code/opencl/evidence/events.csv) record a single session. Device time excludes transfers.

## Read and run in order

| Project | Experiment and artifacts | Checked result |
| --- | --- | --- |
| 32U · Matrix multiplication | [Python](code/matrix.py), [C++](code/flat.cpp), [tile simulator](code/tile_host.cpp), [CUDA](code/tiled.cu), [OpenCL](code/opencl/), [logs](evidence/) | 500 C++ comparisons, 729 host simulations, 688 required cells per GPU kernel plus 197,505 benchmark cells, seven paired timings |
| 32M · Numerical Solvers Across Many Cores | [Fortran, MPI and Julia](32M-heat/), [errors](32M-heat/results/errors.csv), [timings](32M-heat/results/timing.csv) | Eight MPI fields matched serial output. The observed order approached two. Two ranks had the fastest median here. |
| 32D · Mixed Precision With Error Budgets | [Julia, MPFR and CUDA C++](32D-mixed/), [iterations](32D-mixed/results/trace.csv), [summary](32D-mixed/results/summary.csv) | At condition number 4,194,304 the residual passed at step five. Both budgets passed at step eight. |
| 32P · Reproducing Scientific Results Across Accelerators | [CUDA C++, HIP C++, Fortran and OpenCL](32P-reproducing-scientific-results-across-accelerators/), [book](32P-reproducing-scientific-results-across-accelerators/pdf/Accelerators.pdf), [data](32P-reproducing-scientific-results-across-accelerators/results/summary.csv) | The balanced sum lost 25% of its signal on all three measured implementations. |
| 32F · Can Exascale Algorithms Spend Less on Communication? | [C++17, MPI and Python](mpi-study/), [book](mpi-study/pdf/Communication.pdf), [results](mpi-study/results/summary.csv) | Two virtual guests needed 88 iterations and 104,720 payload bytes. Depth eight cut sends from 220 to 66. |

**Hardware limits.** One Windows computer with an Intel UHD GPU was available. The [cross-compilation and preflight logs](evidence/README.md) document the CUDA build and missing `nvcc`. NVIDIA execution, memcheck, synccheck, racecheck and CUDA timings are pending. Intel's [instrumented checks](code/opencl/evidence/diagnostics.log) have narrower coverage. The second physical GPU comparison and a multi-host MPI measurement remain open. [Larger-scale scenarios](mpi-study/results/projections.csv) are projections.

## Verify the archive

For the exact code snapshot, check out `b959b105362cde1a95af9cc898acd37e8198a2e3` in a clone. The book and this guide are in the following publishing commit. From the repository root, use the following Bash commands. Keep LF line endings for byte comparisons. The recorded versions include Python 3.12.14, NumPy 2.3.5, GCC 16.2.0, Julia 1.11.9 and Lean 4.19.0. Use a Python environment with NumPy installed. Do not disable assertions.

```sh
cd books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles
python -B -m unittest discover -s code -v
g++ -std=c++17 -O2 -Wall -Wextra -Werror -pedantic code/flat.cpp -o flat
g++ -std=c++17 -O2 -Wall -Wextra -Werror -pedantic code/tile_host.cpp -o host
./flat
./host
python code/opencl/review.py code/opencl/evidence
(cd lean && lake build && lake env lean --run Main.lean)
julia --startup-file=no 32M-heat/verify.jl 32M-heat/results
python 32D-mixed/verify.py 32D-mixed/results
python -B evidence/replay/replay.py
```

The [exercise map](lean/README.md) links each exercise and companion study to Lean code. The proofs establish properties of mathematical models. The [replay](evidence/replay/) checks saved files and recomputes four reports. Neither substitutes for a new measurement on the target device.

## Measure on another GPU

See the [OpenCL build and run procedure](code/opencl/) for an independent port. For CUDA consult [NVIDIA's device list](https://developer.nvidia.com/cuda-gpus), choose the architecture for the hardware and use a directory that does not yet exist. The example uses compute capability 8.0.

```sh
nvidia-smi
nvcc --version
compute-sanitizer --version
python code/validate_gpu.py fresh-nvidia-run --arch sm_80
```

Check `status.json` and read the three diagnostic logs separately before interpreting the benchmark. Retain the driver version, flags, shape, timing window and source hashes.

## Build this edition

The [Verso project](verso/Series32/) uses the pinned dependency manifest. From the volume directory with Lean 4.19.0 and a Python environment available, run

```sh
cd verso/Series32
python -m pip install reportlab==4.4.9 matplotlib==3.10.3
lake build Book
lake env lean --run Main.lean
python portable.py
python print_book.py
```

The same elaborated manuscript supplies the single-file HTML and the 24-page illustrated PDF. The renderer reads the DejaVu fonts packaged with Matplotlib. Both editions include a tile diagram and a chart of paired times. The text and tables also carry that information. The [original first chapter](chapter-01.md) and earlier edition files remain available.

