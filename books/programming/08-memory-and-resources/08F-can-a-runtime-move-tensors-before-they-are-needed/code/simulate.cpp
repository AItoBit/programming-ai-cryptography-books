#include "model.hpp"
#include <algorithm>
#include <cassert>
#include <iostream>

struct Counts { unsigned stall=0, copies=0, waste=0, hit=0; };
unsigned delay(int id) { return 2 + (widths[id]+255)/256; }
unsigned compute(Request r) { return 3 + r.batch * ((widths[r.id]+1023)/1024); }
unsigned payloadBytes(int id) { return 4*widths[id]; }

Counts replay(const Workload& w,bool enabled,std::ostream* csv=nullptr) {
    validate(w);
    Counts totals;
    int active=-1, pending=-1;
    unsigned remaining=0;
    for (unsigned i=0;i<w.trace.size();++i) {
        const auto r=w.trace[i];
        unsigned stall=0, bytes=0, waste=0, hit=0;
        if (pending>=0) {
            stall+=remaining;
            if (pending==r.id) { active=pending; hit=1; }
            else waste+=payloadBytes(pending);
            pending=-1;
        }
        if (active!=r.id) {
            stall+=delay(r.id);
            bytes+=payloadBytes(r.id);
            active=r.id;
        }
        const int guess=prediction(w.trace,i,enabled);
        if (guess>=0) {
            pending=guess;
            bytes+=payloadBytes(guess);
            const auto duration=delay(guess);
            remaining=duration>compute(r)?duration-compute(r):0;
        }
        if (i+1==w.trace.size() && pending>=0) {
            stall+=remaining;
            waste+=payloadBytes(pending);
        }
        totals.stall+=stall;
        totals.copies+=bytes;
        totals.waste+=waste;
        totals.hit+=hit;
        if (csv) *csv << w.name << ',' << (enabled?"reuse":"demand") << ',' << i
                      << ',' << r.id << ',' << r.batch << ',' << guess
                      << ',' << stall << ',' << bytes << ',' << waste << ',' << hit << '\n';
    }
    return totals;
}

int main() {
    const auto small=Workload{"small",{{0,1},{1,1},{0,1},{1,1}}};
    assert(replay(small,false).stall==104);
    assert(replay(small,true).hit==1);
    assert(replay(small,true).stall==104);
    assert(replay(small,true).waste==16384);
    const auto failed=Workload{"miss",{{0,1},{1,1},{0,1},{2,1}}};
    assert(replay(failed,true).stall>replay(failed,false).stall);
    unsigned refused=0;
    for (const auto& bad : {Workload{"empty",{}}, Workload{"id",{{4,1}}},
                           Workload{"batch",{{0,0}}}}) {
        try { replay(bad,true); } catch (const std::invalid_argument&) { ++refused; }
    }
    assert(refused==3);
    std::cout<<"workload,policy,step,id,batch,guess,stall_units,copy_bytes,waste_bytes,hit\n";
    for (const auto& work : workloads())
        for (bool enabled : {false,true}) replay(work,enabled,&std::cout);
}
