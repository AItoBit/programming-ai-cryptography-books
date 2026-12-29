// Supplement to 32U. Same shapes and integer inputs as tiled.cu, GPU-only OpenCL.
#define CL_TARGET_OPENCL_VERSION 120
#include <CL/cl.h>
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdlib>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

static constexpr char kernels[] = R"CLC(
#if AUDIT
#define EXTRA , __global int4* records, __global unsigned* hits
#define OFFSET 64
#define FINISH records[get_global_id(1)*get_global_size(0)+get_global_id(0)] = record
#define MARK record.z++
#else
#define EXTRA
#define OFFSET 0
#define FINISH ((void)0)
#define MARK ((void)0)
#endif

// An out-of-domain coordinate is padding. A valid coordinate must map into
// the flat input. Counts are per work-item, not a group-wide reduction.
inline int read_padded(__global const int* p, int r, int j, int h, int w,
                       __private int4* record) {
    if (r<0 || r>=h || j<0 || j>=w) return 0;
    const int i = r*w+j;
#if AUDIT
    if (i<0 || i>=h*w) { (*record).x++; return 0; }
    (*record).y++;
#endif
    return p[i+OFFSET];
}

#define WRITE_RESULT do {                      \
    if (row < m && col < n) {                  \
        int index = row*n + col;               \
        CHECK_WRITE                            \
        c[index+OFFSET] = sum;                 \
    }                                          \
} while (0)
#if AUDIT
#define CHECK_WRITE if (index<0 || index>=m*n) {record.x++;break;} \
                    atomic_inc(hits+index); record.w++;
#else
#define CHECK_WRITE
#endif

__kernel void naive(__global const int* a, __global const int* b,
                    __global int* c, int m, int k, int n EXTRA) {
    const int row=get_global_id(1), col=get_global_id(0);
    int4 record=(int4)(0);
    int sum=0;
    if (row<m && col<n) {
        for (int p=0;p<k;++p) {
            int v=read_padded(a,row,p,m,k,&record);
            int w=read_padded(b,p,col,k,n,&record);
            sum+=v*w;
        }
    }
    WRITE_RESULT;
    FINISH;
}

__kernel void tiled(__global const int* a, __global const int* b,
                    __global int* c, int m, int k, int n EXTRA) {
    __local int left[WIDTH][WIDTH],right[WIDTH][WIDTH];
    const int row=get_global_id(1), col=get_global_id(0);
    const int y=get_local_id(1), x=get_local_id(0);
    int4 record=(int4)(0);
    int sum=0;
    for (int start=0;start<k;start+=WIDTH) {
        left[y][x] =read_padded(a,row,start+x,m,k,&record);
        right[y][x]=read_padded(b,start+y,col,k,n,&record);
        barrier(CLK_LOCAL_MEM_FENCE);
        MARK;
        for (int p=0;p<WIDTH;++p) sum+=left[y][p]*right[p][x];
        barrier(CLK_LOCAL_MEM_FENCE);
        MARK;
    }
    WRITE_RESULT;
    FINISH;
}
)CLC";

using V=std::vector<int>;
static_assert(sizeof(int)==4 && sizeof(cl_int)==4);
constexpr int sentinel=0x7f7f7f7f;
int blocks(int a,int b) { return a/b+(a%b!=0); }
void require(bool ok,const std::string& what) {
    if (!ok) throw std::runtime_error(what);
}
void check(cl_int rc,const std::string& op) {
    if (rc!=CL_SUCCESS) throw std::runtime_error(op+" OpenCL error "+std::to_string(rc));
}
template<class T> T prop(cl_device_id d,cl_device_info key) {
    T x{};
    check(clGetDeviceInfo(d,key,sizeof x,&x,nullptr),"device property");
    return x;
}
std::string label(cl_device_id d,cl_device_info key) {
    char buf[1024]={};
    check(clGetDeviceInfo(d,key,sizeof buf,buf,nullptr),"device name");
    return buf;
}
struct Device {
    cl_device_id id{};
    cl_context context{};
    cl_command_queue q{};
    explicit Device(int index) {
        cl_uint count=0;
        check(clGetPlatformIDs(0,nullptr,&count),"list platforms");
        std::vector<cl_platform_id> platforms(count);
        check(clGetPlatformIDs(count,platforms.data(),nullptr),"read platforms");
        for (auto platform:platforms) {
            cl_uint n=0;
            cl_int rc=clGetDeviceIDs(platform,CL_DEVICE_TYPE_GPU,0,nullptr,&n);
            if (rc==CL_DEVICE_NOT_FOUND) continue;
            check(rc,"list GPUs");
            std::vector<cl_device_id> devices(n);
            check(clGetDeviceIDs(platform,CL_DEVICE_TYPE_GPU,n,devices.data(),nullptr),"read GPUs");
            for (auto d:devices) if (index--==0) id=d;
        }
        require(id!=nullptr,"No GPU at requested index (CPU fallback disabled)");
        cl_int rc;
        context=clCreateContext(nullptr,1,&id,nullptr,nullptr,&rc);
        check(rc,"create context");
        q=clCreateCommandQueue(context,id,CL_QUEUE_PROFILING_ENABLE,&rc);
        check(rc,"create in-order profiling queue");
    }
    void info() const {
        std::cout<<"GPU "<<label(id,CL_DEVICE_NAME)<<"\nDriver "<<label(id,CL_DRIVER_VERSION)
            <<"\nDevice "<<label(id,CL_DEVICE_VERSION)<<"\nCompiler "<<label(id,CL_DEVICE_OPENCL_C_VERSION)
            <<"\nTarget selected by the OpenCL driver for this GPU"
            <<"\nCompute units "<<prop<cl_uint>(id,CL_DEVICE_MAX_COMPUTE_UNITS)
            <<"\nMax group size "<<prop<size_t>(id,CL_DEVICE_MAX_WORK_GROUP_SIZE)
            <<"\nLocal bytes "<<prop<cl_ulong>(id,CL_DEVICE_LOCAL_MEM_SIZE)
            <<"\nHost unified memory "<<prop<cl_bool>(id,CL_DEVICE_HOST_UNIFIED_MEMORY)
            <<"\nProfiling resolution (ns) "<<prop<size_t>(id,CL_DEVICE_PROFILING_TIMER_RESOLUTION)<<'\n';
    }
    ~Device() {clReleaseCommandQueue(q);clReleaseContext(context);}
};
struct Buffer {
    Device& d;
    cl_mem p;
    int n;
    Buffer(Device& dev,int count):d(dev),n(count) {
        cl_int rc;
        p=clCreateBuffer(d.context,CL_MEM_READ_WRITE,4*n,nullptr,&rc);
        check(rc,"allocate");
    }
    Buffer(const Buffer&)=delete;
    void put(const V& v) const {
        require(int(v.size())==n,"upload length");
        check(clEnqueueWriteBuffer(d.q,p,CL_TRUE,0,4*n,v.data(),0,nullptr,nullptr),"upload");
    }
    V get() const {
        V v(n);
        check(clEnqueueReadBuffer(d.q,p,CL_TRUE,0,4*n,v.data(),0,nullptr,nullptr),"download");
        return v;
    }
    ~Buffer(){clReleaseMemObject(p);}
};
struct Program {
    cl_program p{};
    cl_kernel kernel[2]{};
    Program(Device& d,int width,bool audit) {
        const char* src=kernels;
        cl_int rc;
        p=clCreateProgramWithSource(d.context,1,&src,nullptr,&rc);
        check(rc,"create program");
        std::string opts="-cl-std=CL1.2 -DWIDTH="+std::to_string(width)
                         +" -DAUDIT="+std::to_string(audit);
        std::cout<<"Build "<<opts<<'\n'<<std::flush;
        rc=clBuildProgram(p,1,&d.id,opts.c_str(),nullptr,nullptr);
        size_t logLength=0;
        check(clGetProgramBuildInfo(p,d.id,CL_PROGRAM_BUILD_LOG,0,nullptr,&logLength),"log length");
        std::vector<char> log(logLength+1);
        if (logLength) check(clGetProgramBuildInfo(p,d.id,CL_PROGRAM_BUILD_LOG,logLength,log.data(),nullptr),"build log");
        if (*log.data()) std::cout<<log.data()<<'\n';
        check(rc,"compile");
        for (int i=0;i<2;i++) {
            kernel[i]=clCreateKernel(p,i?"tiled":"naive",&rc);
            check(rc,"create kernel");
            size_t limit=0;
            check(clGetKernelWorkGroupInfo(kernel[i],d.id,CL_KERNEL_WORK_GROUP_SIZE,
                                               sizeof limit,&limit,nullptr),"query group limit");
            require(limit>=size_t(width*width),"unsupported group size");
        }
        std::cout<<"Build passed\n";
    }
    ~Program() {for (auto k:kernel) clReleaseKernel(k);clReleaseProgram(p);}
};
struct Shape {int m,k,n,width;};
constexpr Shape shapes[]={{2,3,2,2},{1,1,1,16},{16,16,16,16},{17,19,21,16},{35,7,2,16},{513,257,385,16}};
template<typename T>void set(cl_kernel f,int i,T v) {
    check(clSetKernelArg(f,i,sizeof(T),&v),"kernel argument");
}

struct Product {
    Device& d;
    Shape s;
    bool audit;
    int guard;
    size_t local[2],global[2];
    int lanes;
    V a,b,ref;
    Buffer A,B,C,records,hits;
    Program& proc;
    Product(Device& dev,Program& program,Shape shape,bool diag)
        :d(dev),s(shape),audit(diag),guard(audit?64:0),
         local{size_t(s.width),size_t(s.width)},
         global{local[0]*blocks(s.n,s.width),local[1]*blocks(s.m,s.width)},
         lanes(int(global[0]*global[1])),
         a(s.m*s.k+2*guard,sentinel),b(s.k*s.n+2*guard,sentinel),ref(s.m*s.n),
         A(dev,int(a.size())),B(dev,int(b.size())),C(dev,s.m*s.n+2*guard),
         records(dev,audit?4*lanes:1),hits(dev,audit?s.m*s.n:1),proc(program) {
        for (int i=0;i<s.m*s.k;i++) a[guard+i]=i%11-5;
        for (int j=0;j<s.k*s.n;j++) b[guard+j]=3-j%7;
        for (int i=0;i<s.m;i++) for (int j=0;j<s.n;j++)
            for (int p=0;p<s.k;p++) ref[i*s.n+j]+=a[guard+i*s.k+p]*b[guard+p*s.n+j];
        A.put(a);B.put(b);
        for (auto f:proc.kernel) {
            set(f,0,A.p);set(f,1,B.p);set(f,2,C.p);set(f,3,s.m);set(f,4,s.k);set(f,5,s.n);
            if (audit) {set(f,6,records.p);set(f,7,hits.p);}
        }
    }
    void reset() {
        C.put(V(C.n,sentinel));
        if (audit) {records.put(V(4*lanes,-1));hits.put(V(s.m*s.n));}
    }
    void enqueue(int i,cl_event* event=nullptr) {
        check(clEnqueueNDRangeKernel(d.q,proc.kernel[i],2,nullptr,global,local,0,nullptr,event),"enqueue");
    }
    void verify() {
        auto out=C.get();
        for (int i=0;i<guard;i++) require(out[i]==sentinel && out[C.n-1-i]==sentinel,"C guard");
        for (int j=0;j<s.m*s.n;j++)
            require(out[j+guard]==ref[j],"CPU mismatch at cell "+std::to_string(j));
    }
    void test(int i) {
        reset();enqueue(i);verify();
        std::cout<<"PASS "<<(i?"tiled":"naive")<<" "<<s.m<<"x"<<s.k<<"x"<<s.n
                 <<" width="<<s.width<<" cells="<<s.m*s.n<<'\n';
        if (!audit) return;
        require(A.get()==a && B.get()==b,"input or guard changed");
        const auto data=records.get();
        long long reads=0;
        int phases=blocks(s.k,s.width);
        for (int t=0;t<lanes;t++) {
            int row=t/int(global[0]),col=t%int(global[0]);
            bool active=row<s.m && col<s.n;
            require(data[4*t]==0,"out-of-range read or write");
            reads+=data[4*t+1];
            require(data[4*t+2]==(i?2*phases:0),"barrier participation");
            require(data[4*t+3]==int(active),"incorrect lane write count");
        }
        long long want=i?s.m*s.k*blocks(s.n,s.width)+s.k*s.n*blocks(s.m,s.width):2*s.m*s.k*s.n;
        require(reads==want,"logical read count");
        for (auto count:hits.get()) require(count==1,"expected one store per cell");
        std::cout<<"  BOUNDS passed | reads="<<reads<<" | all guards and inputs intact\n"
                 <<"  BARRIERS passed | lanes="<<lanes<<" | barriers_per_lane="<<(i?2*phases:0)<<'\n'
                 <<"  WRITERS passed | one store per cell | writes="<<s.m*s.n<<'\n';
    }
};
cl_ulong stamp(cl_event e,cl_profiling_info key) {
    cl_ulong t=0;
    check(clGetEventProfilingInfo(e,key,sizeof t,&t,nullptr),"event timestamp");
    return t;
}
void benchmark(Device& d) {
    Program program(d,16,false);
    Product product(d,program,shapes[5],false);
    product.test(0);product.test(1);
    for (int i=0;i<5;i++) for (int kernel:{0,1}) {
        product.reset();product.enqueue(kernel);product.verify();
    }
    std::cout<<"Five verified warm-ups per kernel\n";
    std::ofstream times("events.csv",std::ios::binary);
    times.exceptions(std::ios::badbit|std::ios::failbit);
    times<<"kernel,sample,position,launch,start_ns,end_ns\n";
    double result[7][2]{};
    for (int batch=0;batch<7;batch++) for (int pos=0;pos<2;pos++) {
        int kernel=(batch+pos)%2;
        std::array<cl_event,20> events{};
        product.reset();
        for (auto& e:events) product.enqueue(kernel,&e);
        check(clFinish(d.q),"wait for timed batch");
        product.verify(); // Reads only after the last timestamp, as in a resident workload.
        cl_ulong first=0,last=0;
        for (int j=0;j<20;j++) {
            auto a=stamp(events[j],CL_PROFILING_COMMAND_START);
            auto b=stamp(events[j],CL_PROFILING_COMMAND_END);
            require(a<b && a>=last,"event ordering");
            if (j==0) first=a;
            last=b;
            times<<(kernel?"tiled":"naive")<<','<<batch<<','<<pos<<','<<j<<','<<a<<','<<b<<'\n';
            clReleaseEvent(events[j]);
        }
        result[batch][kernel]=double(last-first)/20000000.;
    }
    times.close();
    std::cout<<"All 14 final batch outputs agree with CPU | shape 513x257x385 | width 16\n"
             <<"kernel,sample,ms_per_launch\n"<<std::fixed<<std::setprecision(9);
    for (int i=0;i<7;i++)
        std::cout<<"naive,"<<i<<','<<result[i][0]<<"\ntiled,"<<i<<','<<result[i][1]<<'\n';
}

int main(int argc,char** argv) try {
    if (argc!=3) throw std::runtime_error("usage: program info|check|audit|time DEVICE");
    Device d(std::stoi(argv[2]));
    d.info();
    std::string mode=argv[1];
    if (mode=="info") return 0;
    if (mode=="time") {benchmark(d);return 0;}
    require(mode=="check" || mode=="audit","invalid mode");
    const bool audit=mode=="audit";
    Program p2(d,2,audit),p16(d,16,audit);
    for (const auto& shape:shapes) {
        Product p(d,shape.width==2?p2:p16,shape,audit);
        p.test(0);p.test(1);
    }
    return 0;
} catch(const std::exception& e) {
    std::cerr<<"FAIL: "<<e.what()<<'\n';
    return 1;
}
