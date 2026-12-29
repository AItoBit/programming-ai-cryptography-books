// Compile only this translation unit for NVIDIA. See the documented flags.
#include <cuda_runtime.h>
#define ACC_API(name) cuda##name
using DeviceProperties = cudaDeviceProp;
#include "gpu_common.hpp"
