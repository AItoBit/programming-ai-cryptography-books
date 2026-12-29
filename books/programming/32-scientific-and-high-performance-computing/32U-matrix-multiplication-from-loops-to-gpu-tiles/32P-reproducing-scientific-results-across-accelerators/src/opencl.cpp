// Supplementary Intel-compatible backend. Only CL_DEVICE_TYPE_GPU is eligible.
#define CL_TARGET_OPENCL_VERSION 120
#include <CL/cl.h>
#include <chrono>
#include <cstdio>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {
constexpr size_t lanes = 256;
constexpr char source[] = R"CLC(
#pragma OPENCL FP_CONTRACT OFF
__kernel void neighborhood(__global const float *x, __global float *y,
                           const int h, const int w) {
    int i = (int)get_global_id(0);
    if (i >= h*w) return;
    int col = i % w;
    const float north = i >= w ? x[i-w] : 0.0f;
    const float south = i+w < h*w ? x[i+w] : 0.0f;
    const float west  = col > 0 ? x[i-1] : 0.0f;
    const float east  = col+1 < w ? x[i+1] : 0.0f;
    const float a = north + south;
    const float b = west + east;
    y[i] = 0.5f*x[i] + 0.125f*(a+b);
}

__kernel void reduce256(__global const float *in, __global float *out, const int n) {
    __local float a[256];
    int t = (int)get_local_id(0), i = (int)get_global_id(0);
    a[t] = i < n ? in[i] : 0.0f;
    // Even padded lanes participate in every barrier.
    for (int s = 128; s > 0; s >>= 1) {
        barrier(CLK_LOCAL_MEM_FENCE);
        if (t < s) a[t] += a[t+s];
    }
    if (!t) out[get_group_id(0)] = a[0];
}
)CLC";

void check(cl_int e, const char *operation) {
    if (e != CL_SUCCESS)
        throw std::runtime_error(std::string(operation)+" returned "+std::to_string(e));
}

struct Resources {
    cl_context ctx{};
    cl_command_queue q{};
    cl_program prog{};
    cl_kernel stencil{}, reduce{};
    cl_mem input{}, output{}, scratch[2]{};
    ~Resources() {
        if (q) clFinish(q);
        for (auto m : {input, output, scratch[0], scratch[1]})
            if (m) clReleaseMemObject(m);
        if (stencil) clReleaseKernel(stencil);
        if (reduce) clReleaseKernel(reduce);
        if (prog) clReleaseProgram(prog);
        if (q) clReleaseCommandQueue(q);
        if (ctx) clReleaseContext(ctx);
    }
};

cl_device_id gpu_at(int index) {
    cl_uint count = 0;
    check(clGetPlatformIDs(0,nullptr,&count),"platform count");
    std::vector<cl_platform_id> platforms(count);
    if (count) check(clGetPlatformIDs(count,platforms.data(),nullptr),"platforms");
    for (auto p : platforms) {
        cl_uint n = 0;
        cl_int e = clGetDeviceIDs(p,CL_DEVICE_TYPE_GPU,0,nullptr,&n);
        if (e == CL_DEVICE_NOT_FOUND) continue;
        check(e,"GPU count");
        std::vector<cl_device_id> devs(n);
        check(clGetDeviceIDs(p,CL_DEVICE_TYPE_GPU,n,devs.data(),nullptr),"GPUs");
        for (auto d : devs) if (index-- == 0) return d;
    }
    throw std::runtime_error("OpenCL GPU index unavailable");
}

template<class T> T property(cl_device_id d, cl_device_info prop) {
    T value{};
    check(clGetDeviceInfo(d,prop,sizeof(value),&value,nullptr),"device property");
    return value;
}

std::string label(cl_device_id d, cl_device_info prop) {
    char data[1024]{};
    check(clGetDeviceInfo(d,prop,sizeof(data),data,nullptr),"device string");
    std::string s(data);
    while (!s.empty() && s.back() == ' ') s.pop_back();
    return s;
}

template<class T> void arg(cl_kernel k, cl_uint index, T value) {
    check(clSetKernelArg(k,index,sizeof(value),&value),"kernel argument");
}
} // namespace

extern "C" int run_gpu(const float *x, float *y, float *sum, int h, int w,
                        int device, int trials, double *ms, char *info, int info_len) {
    if (!info || info_len < 1) return 1;
    try {
        if (h < 1 || w < 1 || 1LL*h*w > 16000000 || device < 0 || trials < 1 ||
            !x || !y || !sum || !ms) throw std::runtime_error("Invalid arguments");
        cl_device_id d = gpu_at(device);
        auto platform = property<cl_platform_id>(d,CL_DEVICE_PLATFORM);
        char pname[1024]{};
        check(clGetPlatformInfo(platform,CL_PLATFORM_NAME,sizeof(pname),pname,nullptr),
              "platform name");
        auto fp = property<cl_device_fp_config>(d,CL_DEVICE_SINGLE_FP_CONFIG);
        if (!(fp & CL_FP_ROUND_TO_NEAREST))
            throw std::runtime_error("round-to-nearest unavailable");
        const char *opts = "-cl-std=CL1.2";
        std::ostringstream desc;
        desc << label(d,CL_DEVICE_NAME) << " | GPU index " << device
             << " | driver " << label(d,CL_DRIVER_VERSION)
             << " | " << label(d,CL_DEVICE_VERSION)
             << " | " << label(d,CL_DEVICE_OPENCL_C_VERSION)
             << " " << opts << " FP_CONTRACT OFF"
             << " | platform " << pname
             << " | compute_units=" << property<cl_uint>(d,CL_DEVICE_MAX_COMPUTE_UNITS)
             << " | max_clock_MHz=" << property<cl_uint>(d,CL_DEVICE_MAX_CLOCK_FREQUENCY)
             << " | global_mem_bytes=" << property<cl_ulong>(d,CL_DEVICE_GLOBAL_MEM_SIZE)
             << " | unified_memory=" << property<cl_bool>(d,CL_DEVICE_HOST_UNIFIED_MEMORY)
             << " | fp32_flags=" << fp << " | group_size=" << lanes;
#ifdef __VERSION__
        desc << " | host " << __VERSION__;
#endif
        Resources r;
        cl_int e;
        const cl_context_properties props[] = {
            CL_CONTEXT_PLATFORM,reinterpret_cast<cl_context_properties>(platform),0};
        r.ctx = clCreateContext(props,1,&d,nullptr,nullptr,&e);
        check(e,"context");
        r.q = clCreateCommandQueue(r.ctx,d,0,&e);
        check(e,"in-order queue");
        const char *src = source;
        r.prog = clCreateProgramWithSource(r.ctx,1,&src,nullptr,&e);
        check(e,"program");
        e = clBuildProgram(r.prog,1,&d,opts,nullptr,nullptr);
        if (e != CL_SUCCESS) {
            size_t bytes = 0;
            clGetProgramBuildInfo(r.prog,d,CL_PROGRAM_BUILD_LOG,0,nullptr,&bytes);
            std::vector<char> log(bytes+1);
            clGetProgramBuildInfo(r.prog,d,CL_PROGRAM_BUILD_LOG,bytes,log.data(),nullptr);
            throw std::runtime_error("Build failed "+std::to_string(e)+" "+log.data());
        }
        r.stencil = clCreateKernel(r.prog,"neighborhood",&e);
        check(e,"stencil kernel");
        r.reduce = clCreateKernel(r.prog,"reduce256",&e);
        check(e,"reduction kernel");
        for (auto k : {r.stencil,r.reduce}) {
            size_t max_group = 0;
            check(clGetKernelWorkGroupInfo(k,d,CL_KERNEL_WORK_GROUP_SIZE,
                  sizeof(max_group),&max_group,nullptr),"kernel work-group limit");
            if (max_group < lanes)
                throw std::runtime_error("256-lane groups unsupported on this GPU");
        }
        const int n = h*w;
        const size_t bytes = n*sizeof(float);
        const size_t groups = (n+lanes-1)/lanes;
        const size_t global = groups*lanes;
        r.input = clCreateBuffer(r.ctx,CL_MEM_READ_ONLY,bytes,nullptr,&e);
        check(e,"input");
        r.output = clCreateBuffer(r.ctx,CL_MEM_READ_WRITE,bytes,nullptr,&e);
        check(e,"output");
        for (auto &buf : r.scratch) {
            buf = clCreateBuffer(r.ctx,CL_MEM_READ_WRITE,groups*sizeof(float),nullptr,&e);
            check(e,"partials");
        }
        arg(r.stencil,0,r.input);
        arg(r.stencil,1,r.output);
        arg(r.stencil,2,h);
        arg(r.stencil,3,w);

        using Clock = std::chrono::steady_clock;
        for (int rep=-3; rep<trials; ++rep) {
            auto start = Clock::now();
            check(clEnqueueWriteBuffer(r.q,r.input,CL_TRUE,0,bytes,x,0,nullptr,nullptr),
                  "write input");
            check(clEnqueueNDRangeKernel(r.q,r.stencil,1,nullptr,&global,&lanes,
                                        0,nullptr,nullptr),"enqueue stencil");
            cl_mem current = r.output;
            int pass = 0;
            for (int count = n; count > 1; ++pass) {
                size_t blocks = (count+lanes-1)/lanes;
                size_t padded = blocks*lanes;
                cl_mem next = r.scratch[pass%2];
                arg(r.reduce,0,current);
                arg(r.reduce,1,next);
                arg(r.reduce,2,count);
                check(clEnqueueNDRangeKernel(r.q,r.reduce,1,nullptr,&padded,&lanes,
                                            0,nullptr,nullptr),"enqueue reduction");
                current = next;
                count = static_cast<int>(blocks);
            }
            check(clEnqueueReadBuffer(r.q,r.output,CL_TRUE,0,bytes,y,0,nullptr,nullptr),
                  "read grid");
            check(clEnqueueReadBuffer(r.q,current,CL_TRUE,0,sizeof(float),sum,0,nullptr,nullptr),
                  "read scalar");
            check(clFinish(r.q),"synchronize");
            auto end = Clock::now();
            if (rep >= 0)
                ms[rep] = std::chrono::duration<double,std::milli>(end-start).count();
        }
        std::snprintf(info,info_len,"%s",desc.str().c_str());
        return 0;
    } catch (const std::exception &ex) {
        std::snprintf(info,info_len,"%s",ex.what());
        return 1;
    }
}
