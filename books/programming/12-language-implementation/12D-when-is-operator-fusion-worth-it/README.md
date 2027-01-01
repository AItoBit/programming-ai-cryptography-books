# 12D — When Is Operator Fusion Worth It?

**Draft.** CUDA execution and held-out profitability checks require an authorized NVIDIA GPU with a CUDA 12.8-compatible driver. Page 16 and languages.json assign MLIR, C++ and CUDA. Lean 4 supplements those implementations.

- `code/chain.mlir` has both scalar variants. `bash code/check.sh` retains the lowered LLVM dialect and translated LLVM IR, links through Clang 18 and executes the result using GCC 13's C++20 harness. Ubuntu's versioned packages provide MLIR 19, Clang 18 and GCC 13. See evidence/runtime.log for patch levels.
- CUDA 12.8.1 uses the NVIDIA redistribution packages (NVCC 12.8.93). Run `NVCC=/path/to/nvcc CUDA_ARCH=sm_80 bash code/check.sh` on supported hardware, setting the target for the device. The script records the driver probe, PTX, CPU pairs and GPU pairs when they exist. Run in a clean checkout for each device. The separate and fused outputs are independently checked after each sample. Use paired medians with the range of pairs. Device events exclude transfers.
- `(cd lean && lake build)` uses Lean 4.19.0 and audits each declaration. Formal semantics, hardware code and timing predictions have separate evidence.
- `data/chains.txt` records the five predeclared workloads. The book explains why the scalar lowering has a narrower scope than the CUDA performance model. `evidence/editions.log` records the source-to-HTML and source-to-PDF parity checks.

Primary material checked 1 January 2027: [LLVM 19.1.7 Linalg source](https://github.com/llvm/llvm-project/blob/llvmorg-19.1.7/mlir/docs/Dialects/Linalg/_index.md), [MLIR integer arithmetic](https://mlir.llvm.org/docs/Dialects/ArithOps/), [CUDA 12.8.1 Programming Guide](https://docs.nvidia.com/cuda/archive/12.8.1/cuda-c-programming-guide/index.html), and [CUDA 12.8 Best Practices Guide](https://docs.nvidia.com/cuda/archive/12.8.0/cuda-c-best-practices-guide/).
