# Reading the Roofline · Draft

Volume 20M, page 24. C++ runs the CPU benchmarks, CUDA contains the device benchmarks and Python checks and summarizes the evidence. [Lean](lean/Roofline.lean) proves the mathematical count and model inequalities.

| Evidence | Location | Status |
| --- | --- | --- |
| C++ checked timings | [raw](evidence/cpu.csv), [summary](evidence/cpu-summary.csv) | Actual CPU measurements |
| CUDA | [source](code/gpu.cu), [compiler](evidence/cuda-compiler.log), [device probe](evidence/cuda-probe.log) | Offline compilation and probe |
| Device timings and numerical validation | Run protocol below on an authorized NVIDIA GPU | Pending |

Reproduce hosted checks with `bash code/check.sh` and build Lean with `cd lean && lake build`. The script needs GCC, Python, CUDA 12.8 and Linux. Record the machine, compiler, CUDA driver and runtime, and preserve stderr.

On an authorized NVIDIA device with compute capability 8.0 or later, use `nvcc -std=c++17 -O3 -gencode arch=compute_80,code=sm_80 -gencode arch=compute_80,code=compute_80 code/gpu.cu -o roof-cuda` and then `./roof-cuda > cuda.csv 2> cuda-device.log`. Process the complete trace with `python3 code/roof.py cuda.csv cuda cuda-summary.csv`. Only device data can close the CUDA part of the study. CPU logical bytes are not measured device transfers. The C++ and CUDA programs validate every cell after each sample.
