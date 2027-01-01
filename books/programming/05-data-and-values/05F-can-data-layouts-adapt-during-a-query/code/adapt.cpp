#include <array>
#include <chrono>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <vector>

using U=std::uint64_t;
using Row=std::array<U,6>;
using Rows=std::vector<Row>;
using Cols=std::array<std::vector<U>,6>;
using Clock=std::chrono::steady_clock;

Rows build(std::size_t n) {
    Rows out(n);
    for (std::size_t i=0;i<n;++i)
        for (std::size_t j=0;j<6;++j) out[i][j]=(17*i+31*j+3)%101;
    return out;
}
Cols columns(const Rows& rows) {
    Cols out;
    for (auto& col:out) col.resize(rows.size());
    for (std::size_t i=0;i<rows.size();++i)
        for (std::size_t j=0;j<6;++j) out[j][i]=rows[i][j];
    return out;
}
Rows rows(const Cols& cols) {
    Rows out(cols[0].size());
    for (std::size_t i=0;i<out.size();++i)
        for (std::size_t j=0;j<6;++j) out[i][j]=cols[j][i];
    return out;
}

template<class Get>
U query(Get read,std::size_t n,bool narrow,unsigned seed) {
    U sum=0;
    if (narrow) {
        for (std::size_t i=0;i<n;++i) {
            const U key=read(i,0);
            if ((key+seed)%7<3) sum+=key;
        }
    } else if (n!=0) {
        const std::size_t probes=n/8+1;
        for (std::size_t i=0;i<probes;++i) {
            const auto row=(i*29023ull+seed*953ull)%n;
            for (unsigned j=0;j<6;++j) sum+=read(row,j);
        }
    }
    return sum;
}

std::int64_t ns(Clock::time_point t) {
    return std::chrono::duration_cast<std::chrono::nanoseconds>(Clock::now()-t).count();
}

bool choose(std::uint64_t overhead,std::int64_t saved,std::uint64_t queries) {
    return saved>0 && queries > overhead/static_cast<std::uint64_t>(saved);
}
int main(int argc,char** argv) {
    if(argc!=2) return 2;
    if (std::string(argv[1])=="--policy") {
        for (unsigned i=0;i<4;++i) {
            if(i) std::cout<<',';
            const bool selected=i==0 ? choose(30,5,6) : i==1 ? choose(30,5,7)
                : i==2 ? choose(30,0,64) : choose(30,-5,64);
            std::cout<<(selected ? "switch" : "retain");
        }
        std::cout<<'\n';
        return 0;
    }
    const auto n=std::stoul(argv[1]);
    const auto r=build(n);
    const auto c=columns(r);
    if(rows(c)!=r) throw std::logic_error("conversion changed rows");
    for(bool narrow:{true,false}) {
        for(unsigned pair=0;pair<9;++pair) {
            const auto start=Clock::now();
            if(narrow) {
                auto converted=columns(r);
                const auto elapsed=ns(start);
                if(converted!=c) throw std::logic_error("conversion failed");
                std::cout<<"convert,"<<n<<",narrow,"<<pair<<",0,switch,"<<elapsed<<",0\n";
            } else {
                auto converted=rows(c);
                const auto elapsed=ns(start);
                if(converted!=r) throw std::logic_error("conversion failed");
                std::cout<<"convert,"<<n<<",wide,"<<pair<<",0,switch,"<<elapsed<<",0\n";
            }
            for(unsigned horizon:{1,4,16,64}) {
                U control=0;
                for(unsigned j=0;j<2;++j) {
                    const bool useSwitch=(pair+j)%2!=0;
                    const auto begin=Clock::now();
                    U sum=0;
                    if (narrow && useSwitch) {
                        const auto converted=columns(r);
                        for(unsigned q=0;q<horizon;++q)
                            sum+=query([&](auto i,auto k){return converted[k][i];},n,narrow,pair+q);
                    } else if (!narrow && useSwitch) {
                        const auto converted=rows(c);
                        for(unsigned q=0;q<horizon;++q)
                            sum+=query([&](auto i,auto k){return converted[i][k];},n,narrow,pair+q);
                    } else if(narrow) {
                        for(unsigned q=0;q<horizon;++q) sum+=query([&](auto i,auto k){return r[i][k];},n,narrow,pair+q);
                    } else {
                        for(unsigned q=0;q<horizon;++q) sum+=query([&](auto i,auto k){return c[k][i];},n,narrow,pair+q);
                    }
                    const auto spent=ns(begin);
                    if(j==0) control=sum;
                    else if(control!=sum) throw std::logic_error("unequal query checksums");
                    std::cout<<"phase,"<<n<<','<<(narrow?"narrow":"wide")<<','<<pair<<','<<horizon<<','
                             <<(useSwitch?"switch":"static")<<','<<spent<<','<<sum<<'\n';
                }
            }
        }
    }
}

