// Replay the FP64 residual stage of the mixed trajectories. Each task is one
// row of a frozen trial. Use --fmad=false in nvcc or -ffp-contract=off in Clang.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>
#ifndef CPU_ONLY
#include <cuda_runtime.h>
#define FN __host__ __device__
#else
#define FN
#endif

namespace {
constexpr int n = 16;
struct Trial {
    double tau;
    double x[n];
};

FN double residual(const Trial &v, int i) {
    double a = (1.0 - v.tau) / n;
    double dot = 0.0;
    for (int j=0; j<n; ++j) {
        double Aij = (i==j ? 1.0 : 0.0) - a;
        dot = dot + Aij*v.x[j];
    }
    return ((i%2==0 ? 1.0 : -1.0) + v.tau) - dot;
}

#ifndef CPU_ONLY
__global__ void residuals(const Trial* trials, double* out, int total) {
    int k = blockIdx.x * blockDim.x + threadIdx.x;
    if (k<total) out[k] = residual(trials[k/n], k%n);
}
void check(cudaError_t e) {
    if (e!=cudaSuccess) throw std::runtime_error(cudaGetErrorString(e));
}
template<class T> struct DeviceBuffer {
    T *p = nullptr;
    explicit DeviceBuffer(size_t count) {
        check(cudaMalloc(reinterpret_cast<void**>(&p), sizeof(T)*count));
    }
    ~DeviceBuffer() { if (p) (void)cudaFree(p); }
    DeviceBuffer(const DeviceBuffer&) = delete;
    DeviceBuffer& operator=(const DeviceBuffer&) = delete;
};
#endif

void replay(const std::vector<Trial>& v, std::vector<double>& out) {
    int total = static_cast<int>(out.size());
#ifdef CPU_ONLY
    std::cout << "CPU verification only\n";
    for (int k=0; k<total; ++k) out[k] = residual(v[k/n],k%n);
#else
    check(cudaSetDevice(0));
    cudaDeviceProp p{};
    check(cudaGetDeviceProperties(&p,0));
    int driver = 0;
    check(cudaDriverGetVersion(&driver));
    std::cout << "CUDA device 0: " << p.name << ", sm_" << p.major << p.minor
              << ", driver API " << driver << ", CUDA headers " << CUDART_VERSION << '\n';
    DeviceBuffer<Trial> vx(v.size());
    DeviceBuffer<double> vr(out.size());
    check(cudaMemcpy(vx.p,v.data(),sizeof(Trial)*v.size(),cudaMemcpyHostToDevice));
    residuals<<<(total+127)/128,128>>>(vx.p,vr.p,total);
    check(cudaGetLastError());
    check(cudaDeviceSynchronize());
    check(cudaMemcpy(out.data(),vr.p,sizeof(double)*out.size(),cudaMemcpyDeviceToHost));
#endif
}
} // namespace

int main(int argc, char** argv) try {
    if (argc!=2) throw std::runtime_error("usage: replay vectors.csv");
    std::ifstream f(argv[1]);
    std::string line;
    if (!std::getline(f,line) || line.find("p,step,row,x,residual64")!=0)
        throw std::runtime_error("wrong CSV header");
    std::vector<Trial> v;
    std::vector<double> expected;
    int prev_p=-1, prev_step=-1;
    while (std::getline(f,line)) {
        std::replace(line.begin(),line.end(),',',' ');
        std::istringstream row(line);
        int p, step, i;
        double x, r;
        if (!(row>>p>>step>>i>>x>>r) || !std::isfinite(x) || !std::isfinite(r)
            || p<0 || p>46 || step<0 || step>8 || i!=1+int(expected.size()%n))
            throw std::runtime_error("invalid trajectory row");
        if (i==1) {
            if (p<prev_p || step!=(p==prev_p ? prev_step+1 : 0))
                throw std::runtime_error("trajectory order changed");
            prev_p=p;
            prev_step=step;
            v.push_back(Trial{std::ldexp(1.0,-p),{}});
        }
        if (p!=prev_p || step!=prev_step)
            throw std::runtime_error("mixed trajectory rows");
        v.back().x[i-1]=x;
        expected.push_back(r);
    }
    if (v.empty() || expected.size()!=n*v.size())
        throw std::runtime_error("empty or truncated trajectory");
    std::vector<double> out(expected.size());
    replay(v,out);
    for (size_t k=0;k<out.size();++k) {
        if (out[k]!=expected[k]) {
            std::fprintf(stderr,"mismatch at data row %zu: %.17g vs %.17g\n",
                        k+1,out[k],expected[k]);
            return 1;
        }
    }
    std::cout << "PASS " << v.size() << " iterates, " << out.size()
              << " FP64 residual entries, zero numerical differences\n";
    return 0;
} catch (const std::exception& e) {
    std::cerr << e.what() << '\n';
    return 1;
}
