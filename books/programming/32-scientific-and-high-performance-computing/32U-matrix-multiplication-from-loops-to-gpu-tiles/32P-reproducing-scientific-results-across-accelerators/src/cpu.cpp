// Serial C++17 control with explicit storage and the same tree as the GPU.
#include <algorithm>
#include <array>
#include <chrono>
#include <cstdio>
#include <vector>

static float reduce(const float* input, int n, float* scratch) {
    for (;;) {
        const int blocks = (n+255)/256;
        for (int k=0;k<blocks;k++) {
            std::array<float,256> a{};
            int count = std::min(256,n-256*k);
            std::copy_n(input+256*k,count,a.data());
            for (int s=128;s>0;s/=2)
                for (int t=0;t<s;t++) a[t] = a[t] + a[t+s];
            // Serial blocks consume their source before overwriting any partial.
            scratch[k]=a[0];
        }
        if (blocks==1) return scratch[0];
        input=scratch;
        n=blocks;
    }
}
extern "C" int run_gpu(const float* x, float* y, float* sum, int h, int w,
                       int device, int trials, double* ms, char* info, int len) {
    if (device!=0) {
        std::snprintf(info,len,"CPU control accepts index 0 only");
        return 1;
    }
    std::snprintf(info,len,"serial C++ CPU control, binary32, strict FP, group=256");
    const int n=h*w;
    std::vector<float> u(n),v(n),tmp((n+255)/256);
    using Clock=std::chrono::steady_clock;
    for(int r=-3;r<trials;r++) {
        auto start=Clock::now();
        std::copy_n(x,n,u.data());
        for(int i=0;i<h;i++) for(int j=0;j<w;j++) {
            const int k=i*w+j;
            float a=(i==0?0.f:u[k-w])+(i+1==h?0.f:u[k+w]);
            float b=(j==0?0.f:u[k-1])+(j+1==w?0.f:u[k+1]);
            v[k]=0.5f*u[k]+0.125f*(a+b);
        }
        *sum=reduce(v.data(),n,tmp.data());
        std::copy_n(v.data(),n,y);
        auto stop=Clock::now();
        if (r>=0) ms[r]=std::chrono::duration<double,std::milli>(stop-start).count();
    }
    return 0;
}
