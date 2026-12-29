// Portable host front end. Link with exactly one backend, including Fortran.
#include <array>
#include <cctype>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

extern "C" int run_gpu(const float *x, float *y, float *sum, int h, int w,
                       int device, int trials, double *ms, char *info, int info_len);

static int number(const char *s, int low, int high) {
    std::size_t k;
    int n = std::stoi(s,&k);
    if (s[k] || n<low || n>high) throw std::runtime_error("integer out of range");
    return n;
}

int main(int argc, char **argv) try {
    static_assert(sizeof(float)==4 && std::numeric_limits<float>::is_iec559);
    const std::uint16_t endian = 1;
    if (*reinterpret_cast<const unsigned char*>(&endian)!=1)
        throw std::runtime_error("little-endian host required");
    if (argc!=7) throw std::runtime_error(
        "usage: bench INPUT.f32 ROWS COLS DEVICE TRIALS OUTPUT.f32");
    int h=number(argv[2],1,16000000), w=number(argv[3],1,16000000);
    int dev=number(argv[4],0,1023), trials=number(argv[5],1,10000);
    if (1LL*h*w>16000000) throw std::runtime_error("grid too large");
    if (std::string(argv[1])==argv[6] || std::ifstream(argv[6],std::ios::binary))
        throw std::runtime_error("choose a new output path");
    int n=h*w;
    std::vector<float> x(n), y(n,std::numeric_limits<float>::quiet_NaN());
    std::vector<double> ms(trials);
    float sum=std::numeric_limits<float>::quiet_NaN();
    std::array<char,8192> info{};
    std::ifstream in(argv[1],std::ios::binary);
    if (!in.read(reinterpret_cast<char*>(x.data()),4*n) || in.peek()!=EOF)
        throw std::runtime_error("input length does not match grid");
    for (float z:x) if (!std::isfinite(z)) throw std::runtime_error("invalid input");
    int rc=run_gpu(x.data(),y.data(),&sum,h,w,dev,trials,ms.data(),info.data(),int(info.size()));
    info.back()=0;
    if (rc!=0) throw std::runtime_error(std::string("backend failed: ")+info.data());
    for (float z:y) if (!std::isfinite(z)) throw std::runtime_error("invalid stencil result");
    if (!std::isfinite(sum)) throw std::runtime_error("invalid sum");
    for (double t:ms) if (!std::isfinite(t) || t<=0)
        throw std::runtime_error("invalid duration, try a larger grid");
    std::ofstream out(argv[6],std::ios::binary);
    out.exceptions(std::ios::badbit | std::ios::failbit);
    out.write(reinterpret_cast<const char*>(y.data()),4*n);
    out.write(reinterpret_cast<const char*>(&sum),4);
    out.close();
    std::cout<<"backend=";
    for (const char *s=info.data();*s;++s) std::cout<<(std::isspace((unsigned char)*s)?' ':*s);
    std::cout<<"\nhost_compiler=";
#if defined(__clang__)
    std::cout<<"Clang "<<__clang_version__;
#elif defined(_MSC_VER)
    std::cout<<"MSVC "<<_MSC_FULL_VER;
#elif defined(__GNUC__)
    std::cout<<"GCC "<<__VERSION__;
#else
    std::cout<<"unspecified";
#endif
    std::cout<<"\ntrial,total_ms\n"<<std::setprecision(17);
    for (int j=0;j<trials;++j) std::cout<<j+1<<','<<ms[j]<<'\n';
    return 0;
} catch (const std::exception &e) {
    std::cerr<<e.what()<<'\n';
    return 1;
}
