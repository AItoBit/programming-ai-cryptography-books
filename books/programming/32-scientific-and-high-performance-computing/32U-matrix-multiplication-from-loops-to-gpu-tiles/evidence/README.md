# 32U reproducibility record

The CPU reference checks passed. Clang generated PTX and a Linux host object from the CUDA source. The native NVIDIA run stopped at the compiler check. The only local GPU measurements come from the [separate Intel OpenCL experiment](../code/opencl/README.md).

Run the commands below from the 32U directory containing `code/` and `evidence/`. The relative toolchain paths refer to the build machine's layout. Substitute local installations when repeating the tests.

## CPU reference and pipeline tests

The [baseline run](cpu/python.log) passed seven tests with Python 3.12.14. The [extended run](cpu/with_pipeline.log) includes those seven and two tests using simulated subprocesses. The latter check that the pipeline stops at each possible failure, refuses to reuse a directory and rejects unequal summaries. All nine passed. The stage names printed in this log describe the simulated subprocesses.

```powershell
Push-Location code
python -B -m unittest -v test_matrix test_timing
Pop-Location
python -B -m unittest discover -s code -v
```

The [native host checks](cpu/host.log) used MSYS2 UCRT64 GCC 16.2.0, revision 9, on Windows. The compiler was `../ftcheck/u/bin/c++.exe` with that directory on `PATH`. The first executable passed 500 comparisons plus stride and boundary checks. The second compared 729 simulated tile configurations with the reference. Assertions were enabled.

```powershell
c++.exe --sysroot=../ftcheck/u -std=c++17 -O2 -Wall -Wextra -Werror -pedantic code/flat.cpp -static -o ../flat.exe
../flat.exe
c++.exe --sysroot=../ftcheck/u -std=c++17 -O2 -Wall -Wextra -Werror -pedantic code/tile_host.cpp -static -o ../tile_host.exe
../tile_host.exe
```

## CUDA cross-compilation

The [two commands](cuda/build-command.txt) ran under Windows with [LLVM-MinGW Clang 23.1.8](cuda/compiler.log). The compiler was `../tools/llvm/llvm-mingw-20261215-ucrt-x86_64/bin/clang++.exe`. The Linux host target used a Debian 12 sysroot and libstdc++ 12 headers under `../acc-check/sys`. The merged toolkit tree at `../acc-check/cuda` contained CUDA Runtime 12.9.79, CUDA compiler headers 12.9.86, CCCL 12.9.27 and cuRAND headers 10.3.10.19. Both commands used C++17, `-O2` and `-ffp-contract=off`.

Both commands [exited successfully](cuda/compile.log). An independent rebuild with the same toolchain and fresh output paths reproduced both files byte for byte. [SHA256SUMS](cuda/SHA256SUMS) records the full outputs, which can be regenerated locally. To check them, run `sha256sum -c` on that manifest **from the directory containing the two generated files**.

The [numbered PTX excerpt](cuda/ptx-excerpt.log) shows PTX 8.8 targeting `sm_80`, one naive kernel and two tiled kernels. Each tiled kernel has two shared arrays and two static `bar.sync` sites. These instructions establish what Clang emitted. They cannot establish runtime synchronization, freedom from races or numerical correctness. No executable was linked in this step.

## Native NVIDIA run

The [compiler check](nvidia/compiler.log) failed because Windows could not find `nvcc`. The [stage record](nvidia/status.json) shows every later stage as `not run`. Hardware discovery, CUDA execution, Compute Sanitizer checks and CUDA timing all remain pending. The requested architecture `sm_80` was a command-line parameter. No physical device was identified by this run.

The run used a fresh output directory in a source export without Git metadata. The [revision record](nvidia/revision.txt) reflects that limitation. The four SHA-256 values in `inputs` cover the exact bytes of the LF-terminated files in `code/`. Preserve LF endings to compare those hashes.

To repeat the native sequence, choose an unused directory and set `--arch` for the actual NVIDIA GPU. The driver stops at the first failure and preserves earlier logs. Review the diagnostic logs before interpreting any timings.

```powershell
python -B code/validate_gpu.py ../fresh-nvidia-run --arch sm_80
```
