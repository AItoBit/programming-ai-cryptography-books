## Intel GPU via OpenCL

The Windows build used Clang 23.1.8 from LLVM-MinGW 20261215, system OpenCL.dll and [Khronos OpenCL headers v2025.07.22](https://github.com/KhronosGroup/OpenCL-Headers/tree/8a97ebc88daa3495d6f57ec10bb515224400186f). The following PowerShell commands build from the study directory on a Windows x64 machine with LLVM-MinGW and a working OpenCL GPU driver. The DEF file lists only the loader functions that the backend calls.

```powershell
git clone --depth 1 --branch v2025.07.22 https://github.com/KhronosGroup/OpenCL-Headers.git headers
$names = [regex]::Matches((Get-Content -Raw src/opencl.cpp),'\bcl[A-Z]\w+(?=\()') | ForEach-Object { $_.Value } | Sort-Object -Unique
@('LIBRARY OpenCL.dll','EXPORTS') + $names | Set-Content OpenCL.def -Encoding ascii
llvm-dlltool -m i386:x86-64 -d OpenCL.def -l libOpenCL.a
clang++ -O3 -std=c++17 -ffp-contract=off -fno-fast-math -DNDEBUG -Wall -Wextra -Iheaders src/main.cpp src/opencl.cpp libOpenCL.a -o bench-cl.exe
```

On Linux with OpenCL headers, the ICD loader and a GPU driver, the corresponding command is

```sh
c++ -O3 -std=c++17 -ffp-contract=off -fno-fast-math -DNDEBUG src/main.cpp src/opencl.cpp -lOpenCL -o bench-cl
```

Device indices enumerate only GPU devices across OpenCL platforms. A missing index fails the run. Both kernels require a 256-work-item group. The program builds kernels once using OpenCL C 1.2 with FP_CONTRACT OFF. Each trial uses an in-order queue, a blocking input write, the five-point stencil, a reduction kernel per level, blocking reads of the field and scalar and queue completion. On unified-memory graphics, these transfers are API-level operations. They do not establish physical PCIe traffic. The reported maximum clock is a driver limit. Clock frequency was not sampled.
