# Matrix Multiplication from Loops to GPU Tiles

32U is a work in progress. The current draft covers the scalar product,
blocked loops, flat C++ storage and a rectangular shared-memory CUDA
kernel, followed by a timing comparison and a guide to recording validation. See [the draft PDF](pdf/32U_Draft.pdf) and [source notes](SOURCES.md).

## Reproduce the checks

Run these commands from this directory.

```bash
python3 -m unittest discover -s code -v
g++ -std=c++17 -O2 -Wall -Wextra -Werror -pedantic code/flat.cpp -o /tmp/32u-flat
/tmp/32u-flat
g++ -std=c++17 -O2 -Wall -Wextra -Werror -pedantic code/tile_host.cpp -o /tmp/32u-tile-host
/tmp/32u-tile-host
nvcc -std=c++17 -arch=sm_80 code/tiled.cu -o /tmp/32u-tiled
/tmp/32u-tiled
/tmp/32u-tiled --benchmark > /tmp/32u-timing.txt
python3 code/timing.py /tmp/32u-timing.txt
python3 code/validate_gpu.py /tmp/32u-run --arch sm_80
```

The CUDA chapter was compiled and linked with NVIDIA CUDA 13.5.79 for
compute capability 8.0. Set the target for your device if it differs.
The host tile lab passed 729 shape comparisons and also passed AddressSanitizer
and UndefinedBehaviorSanitizer with leak detection disabled in the sandbox.
The CUDA executable reached the runtime, which reported an incompatible
driver. On a compatible GPU, the default run compares both kernels to the CPU
reference on five shapes. The benchmark checks its own shape before writing
seven batches per kernel. Device correctness and timings are still pending.

For the PDF, run `python3 pdf/build.py` with ReportLab 4.4.10. For Verso, download the [HTML preview](verso/32U_Verso_Draft.zip) or
follow the [book build instructions](verso/README.md).
