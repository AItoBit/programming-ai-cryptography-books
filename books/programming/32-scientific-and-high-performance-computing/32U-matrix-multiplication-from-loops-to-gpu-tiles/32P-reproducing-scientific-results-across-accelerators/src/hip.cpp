// Compile only this translation unit for AMD with hipcc.
#include <hip/hip_runtime.h>
#define ACC_API(name) hip##name
#define ACC_ON_AMD
using DeviceProperties = hipDeviceProp_t;
#include "gpu_common.hpp"
