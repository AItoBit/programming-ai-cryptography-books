# CUDA and HIP build record

The host exposes one Intel GPU. The two vendor-specific ports were cross-compiled offline. No NVIDIA or AMD driver was used for these checks. Linking with the vendor runtimes, execution on the target hardware, numerical comparison, and timings remain pending.

| Backend | Compiler and headers used for the offline check | Successful outputs |
| --- | --- | --- |
| CUDA C++ | LLVM-MinGW Clang 23.1.8, CUDA Runtime 12.9.79, CUDA compiler headers 12.9.86, CCCL 12.9.27, cuRAND headers 10.3.10.19 | An x86-64 Linux host object and PTX 8.8 targeting sm_80 |
| HIP C++ | LLVM Clang 20.1.8 from MSYS2, ROCm 6.4.3 HIP headers and device libraries, Clang's own HIP runtime wrapper | An x86-64 Linux host object and AMDGCN assembly targeting gfx90a |

Both checks used C++17, optimization level 3 and disabled floating-point contraction. Debian 12 system headers and libstdc++ 12 headers supplied the Linux host environment. Both device outputs contain separate entry points for the stencil and reduction. The generated reductions contain nine barriers and eight successive stride-halving addition stages. There are no hardware timing or precision results for these ports.

## Build on the target machine

Use the command for the installed toolkit and set the architecture for the physical device. The example targets match the offline check. Run from the root of the experiment.

```sh
nvcc -std=c++17 -O3 -arch=sm_80 --fmad=false --ftz=false \
  src/main.cpp src/cuda.cu -o bench-cuda
hipcc -std=c++17 -O3 -fno-fast-math -ffp-contract=off --offload-arch=gfx90a \
  src/main.cpp src/hip.cpp -o bench-hip
```

Save the actual build command, operating system, toolkit version, physical driver version and any device visibility settings with the results. The driver API version in the executable's metadata describes the API level. It can differ from a vendor driver package number.

## Repeat the offline checks

These commands describe the cross-build. Set `CLANG23` and `CLANG20` to the relevant Clang executables, `SYS` to a Debian 12 sysroot, `CUDA` to a merged CUDA 12.9 toolkit tree and `ROCM` to the ROCm 6.4.3 installation directory. The native builds above remain necessary for execution. The two Clang drivers in the recorded cross-build ran on Windows. The equivalent commands below use Bash syntax.

```bash
host=(-std=c++17 --target=x86_64-linux-gnu --sysroot="$SYS" -nostdinc++
  -isystem "$SYS/usr/include/c++/12"
  -isystem "$SYS/usr/include/x86_64-linux-gnu/c++/12"
  -isystem "$SYS/usr/include/c++/12/backward"
  -isystem "$SYS/usr/include/x86_64-linux-gnu"
  -ffp-contract=off -O3)
cu=(-x cuda --cuda-path="$CUDA" --cuda-gpu-arch=sm_80 src/cuda.cu)
"$CLANG23" "${host[@]}" "${cu[@]}" --cuda-device-only -S -o cuda.ptx
"$CLANG23" "${host[@]}" "${cu[@]}" --cuda-host-only -c -o cuda-host.o
"$CLANG23" "${host[@]}" -c src/main.cpp -o main-host.o
hip=(-isystem "$("$CLANG20" -print-resource-dir)" -include __clang_hip_runtime_wrapper.h
  "${host[@]}" -x hip --rocm-path="$ROCM"
  --rocm-device-lib-path="$ROCM/lib/llvm/lib/clang/19/lib/amdgcn/bitcode"
  --offload-arch=gfx90a -isystem "$ROCM/include" src/hip.cpp)
"$CLANG20" "${hip[@]}" -fsyntax-only
"$CLANG20" "${hip[@]}" --offload-device-only -S -o hip.s
"$CLANG20" "${hip[@]}" --offload-host-only -c -o hip-host.o
```
