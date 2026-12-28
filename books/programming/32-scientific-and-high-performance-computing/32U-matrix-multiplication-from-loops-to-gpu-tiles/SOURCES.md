# Source notes

- NVIDIA, [CUDA Programming Guide 13.2.1, Writing CUDA SIMT Kernels](https://docs.nvidia.com/cuda/archive/13.2.1/cuda-programming-guide/02-basics/writing-cuda-kernels.html). Consulted for shared memory and block synchronization.
- NVIDIA, [CUDA C++ Best Practices Guide 13.5, Shared Memory in Matrix Multiplication](https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/index.html#shared-memory-in-matrix-multiplication-c-ab). Consulted for the cooperative tile-loading pattern. The lab adds independent bounds for arbitrary rectangular edge tiles.

- NVIDIA, [CUDA Programming Guide 13.4.3, Asynchronous Execution](https://docs.nvidia.com/cuda/archive/13.4.3/cuda-programming-guide/02-basics/asynchronous-execution.html). Consulted for event timing and stream order.
- NVIDIA, [Compute Sanitizer documentation](https://docs.nvidia.com/compute-sanitizer/ComputeSanitizer/). Consulted for memcheck, synccheck, racecheck, and the error exit option.
