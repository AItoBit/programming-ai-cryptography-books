# The Performance Cost of Irregular Shapes · Draft

Page 24 of the collection. This volume compares zero padding, masked loads and a dyadic specialization for FP32 row reduction. Python is the reference, trace validator and experiment driver. Triton provides all three kernels. Lean 4 is the additional exact proof model.

- [Kernel source](code/kernels.py) and [complete laboratory](code/study.py)
- [Controls and held-out shapes](data/shapes.csv)
- [Lean statements](lean/Geometry.lean), compiled with `cd lean && lake build`
- [Offline compiler output](evidence/offline.log), [interpreter checks](evidence/interpreter.csv), [verified runtime](evidence/runtime.log)

Run `bash code/check.sh` to reproduce offline and CPU interpreter checks. Device benchmarking needs an authorized NVIDIA GPU, a compatible driver and CUDA-enabled PyTorch. Run `python code/study.py device device.csv` with interpreter mode unset, then `python code/study.py report device.csv`. Archive metadata and all trials. GPU numerical checks, event timings and the held-out performance comparison are pending. The CPU interpreter does not collect timing measurements.
