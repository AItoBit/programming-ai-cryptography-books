#include <cuda_runtime.h>
#include "model.hpp"
#include <chrono>
#include <iostream>
#include <memory>
#include <sstream>

using Clock=std::chrono::steady_clock;
void check(cudaError_t status) {
    if (status!=cudaSuccess) throw std::runtime_error(cudaGetErrorString(status));
}
struct Stream {
    cudaStream_t handle{};
    Stream() { check(cudaStreamCreateWithFlags(&handle,cudaStreamNonBlocking)); }
    ~Stream() { cudaStreamSynchronize(handle); cudaStreamDestroy(handle); }
    Stream(const Stream&)=delete;
    Stream& operator=(const Stream&)=delete;
};
template <bool Host> struct Allocation {
    uint32_t* pointer{};
    explicit Allocation(unsigned count) {
        if constexpr (Host) check(cudaMallocHost(reinterpret_cast<void**>(&pointer),count*sizeof(uint32_t)));
        else check(cudaMalloc(reinterpret_cast<void**>(&pointer),count*sizeof(uint32_t)));
    }
    ~Allocation() { if constexpr (Host) cudaFreeHost(pointer); else cudaFree(pointer); }
    Allocation(const Allocation&)=delete;
    Allocation& operator=(const Allocation&)=delete;
};

__host__ __device__ uint32_t transform(uint32_t x,unsigned batch,unsigned lane) {
    for (unsigned i=0;i<batch;++i) x=1664525u*x+1013904223u;
    return x+lane;
}
__global__ void consume(const uint32_t* input,uint32_t* output,unsigned width,unsigned batch) {
    const unsigned lane=blockIdx.x*blockDim.x+threadIdx.x;
    if(lane<width) output[lane]=transform(input[lane],batch,lane);
}

struct Sample { long long wait_ns=0,elapsed_ns=0; unsigned sent=0,waste=0,hits=0; };
Sample compare(const Workload& w,bool reuse) {
    validate(w);
    unsigned count=0;
    for(const auto& r:w.trace) count+=widths[r.id];
    const auto max_width=widths.back();
    using Host=Allocation<true>;
    using Device=Allocation<false>;
    std::array<std::unique_ptr<Host>,4> inputs;
    for(unsigned id=0;id<inputs.size();++id) {
        inputs[id]=std::make_unique<Host>(widths[id]);
        for(unsigned lane=0;lane<widths[id];++lane)
            inputs[id]->pointer[lane]=uint32_t(8191u*id+lane);
    }
    Device a(max_width),b(max_width),output(count);
    Stream copy,compute;
    uint32_t* current=a.pointer;
    uint32_t* staging=b.pointer;
    int resident=-1,pending=-1;
    Sample sample;
    auto submit=[&](int id,uint32_t* target) {
        unsigned bytes=widths[id]*sizeof(uint32_t);
        check(cudaMemcpyAsync(target,inputs[id]->pointer,bytes,cudaMemcpyHostToDevice,copy.handle));
        sample.sent+=bytes;
    };
    auto wait=[&]() {
        const auto start=Clock::now();
        check(cudaStreamSynchronize(copy.handle));
        sample.wait_ns+=std::chrono::duration_cast<std::chrono::nanoseconds>(Clock::now()-start).count();
    };

    unsigned offset=0;
    const auto start=Clock::now();
    for(unsigned i=0;i<w.trace.size();++i) {
        const auto r=w.trace[i];
        if(pending>=0) {
            wait();
            if(pending==r.id) {
                std::swap(current,staging);
                resident=pending;
                ++sample.hits;
            } else sample.waste+=widths[pending]*sizeof(uint32_t);
            pending=-1;
        }
        if(resident!=r.id) {
            submit(r.id,current);
            wait();
            resident=r.id;
        }
        const auto width=widths[r.id];
        consume<<<(width+255)/256,256,0,compute.handle>>>(current,output.pointer+offset,width,r.batch);
        check(cudaGetLastError());
        const int guess=prediction(w.trace,i,reuse);
        if(guess>=0) {
            pending=guess;
            submit(pending,staging);
        }
        check(cudaStreamSynchronize(compute.handle));
        offset+=width;
    }
    if(pending>=0) {
        wait();
        sample.waste+=widths[pending]*sizeof(uint32_t);
    }
    sample.elapsed_ns=std::chrono::duration_cast<std::chrono::nanoseconds>(Clock::now()-start).count();
    std::vector<uint32_t> result(count);
    check(cudaMemcpy(result.data(),output.pointer,count*sizeof(uint32_t),cudaMemcpyDeviceToHost));
    offset=0;
    for(const auto& r:w.trace) {
        for(unsigned j=0;j<widths[r.id];++j)
            if(result[offset+j]!=transform(inputs[r.id]->pointer[j],r.batch,j))
                throw std::runtime_error("CPU/device value mismatch");
        offset+=widths[r.id];
    }
    return sample;
}

int main(int argc,char**) try {
    int count=0;
    const auto status=cudaGetDeviceCount(&count);
    if(status==cudaErrorNoDevice || status==cudaErrorInsufficientDriver || (status==cudaSuccess && count==0)) {
        std::cerr<<"No compatible CUDA device available: "<<cudaGetErrorString(status)<<'\n';
        return 77;
    }
    check(status);
    if(argc>2) return 2;
    cudaDeviceProp props{};
    int runtime=0,driver=0;
    check(cudaGetDeviceProperties(&props,0));
    check(cudaRuntimeGetVersion(&runtime));
    check(cudaDriverGetVersion(&driver));
    std::cerr<<props.name<<" cc="<<props.major<<'.'<<props.minor
             <<" driver="<<driver<<" runtime="<<runtime<<" engines="<<props.asyncEngineCount<<'\n';
    std::cout<<"workload,policy,repetition,host_wait_ns,total_ns,copy_bytes,waste_bytes,hits\n";
    for(const auto& w:workloads()) {
        for(bool reuse:{false,true}) compare(w,reuse);
        const int repetitions=argc==2?1:7;
        for(int rep=0;rep<repetitions;++rep) {
            for(int slot=0;slot<2;++slot) {
                const bool reuse=(rep+slot)%2!=0;
                const auto result=compare(w,reuse);
                std::cout<<w.name<<','<<(reuse?"reuse":"demand")<<','<<rep<<','
                         <<result.wait_ns<<','<<result.elapsed_ns<<','<<result.sent<<','
                         <<result.waste<<','<<result.hits<<'\n';
            }
        }
    }
} catch(const std::exception& e) {
    std::cerr<<e.what()<<'\n';
    return 1;
}
