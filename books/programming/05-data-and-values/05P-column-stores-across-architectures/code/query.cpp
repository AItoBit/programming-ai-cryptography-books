#include <array>
#include <chrono>
#include <cstdint>
#include <iostream>
#include <string>
#include <vector>

struct Row { std::uint64_t k,v,p1,p2,p3,p4; };
using Sums=std::array<std::uint64_t,8>;
struct Setup {
    std::vector<Row> row;
    std::vector<std::uint64_t> key,value;
    explicit Setup(unsigned n) {
        row.reserve(n); key.reserve(n); value.reserve(n);
        for (unsigned i=0;i<n;++i) {
            const auto k=(37ull*i+11)%97, v=(19ull*i+5)%101;
            row.push_back({k,v,i,i+1ull,i+2ull,i+3ull}); key.push_back(k); value.push_back(v);
        }
    }
};
Sums query(const Setup& d,bool columns,bool group,unsigned cutoff) {
    Sums out{};
    for (std::size_t i=0;i<d.row.size();++i) {
        const auto k=columns?d.key[i]:d.row[i].k;
        const auto v=columns?d.value[i]:d.row[i].v;
        if(k<cutoff) out[group?k%8:0]+=v;
    }
    return out;
}

int main(int argc,char** argv) {
    if(argc!=3) return 2;
    const auto n=static_cast<unsigned>(std::stoul(argv[1])), cutoff=static_cast<unsigned>(std::stoul(argv[2]));
    const Setup d(n);
    for(bool group:{false,true}) {
        for(unsigned p=0;p<17;++p) {
            for(unsigned j=0;j<2;++j) {
                const bool col=(p+j)%2!=0;
                const auto start=std::chrono::steady_clock::now();
                auto sums=query(d,col,group,cutoff);
                const auto elapsed=std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now()-start).count();
                if(p<2) continue;
                std::cout<<(group?"group":"scan")<<','<<p-1<<','<<(j+1)<<','<<(col?"column":"row")<<','<<elapsed;
                for(auto v:sums) std::cout<<','<<v;
                std::cout<<'\n';
            }
        }
    }
}

