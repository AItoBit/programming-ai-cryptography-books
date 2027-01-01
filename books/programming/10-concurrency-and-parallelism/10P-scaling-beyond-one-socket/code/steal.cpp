#include <algorithm>
#include <array>
#include <chrono>
#include <cstdint>
#include <deque>
#include <iostream>
#include <memory>
#include <mutex>
#include <numeric>
#include <omp.h>
#include <sched.h>
#include <stdexcept>
#include <string>
#include <vector>

constexpr unsigned Words=1u<<18;
constexpr unsigned Jobs=96;
using Clock=std::chrono::steady_clock;

struct Job { unsigned id,home,effort; };
struct Lane {
    std::mutex guard;
    std::deque<Job> tasks;
    std::unique_ptr<uint32_t[]> memory{new uint32_t[Words]};
};
struct Measurement {
    std::array<int,Jobs> done{};
    unsigned tasks=0, stolen=0, work=0;
    uint64_t hash=0;
    int cpuBegin=-1,cpuEnd=-1,place=-1;
};

uint32_t word(unsigned owner,unsigned i) {
    return 1664525u*(i+7u*owner)+1013904223u;
}
template <class Read> uint64_t compute(const Job& task,Read read) {
    uint64_t hash=0;
    for(unsigned k=0;k<task.effort;++k)
        hash+=read((k*17+task.id*4096)&(Words-1));
    return hash;
}

std::vector<Job> makeTasks(unsigned team,bool skew) {
    std::vector<Job> jobs;
    for(unsigned id=0;id<Jobs;++id) {
        unsigned home=id%team;
        if(skew && team>1) home=id<72?0:1+id%(team-1);
        jobs.push_back({id,home,32768u+1024u*(id%17)});
    }
    return jobs;
}

bool take(Lane& lane,bool owner,Job& job) {
    std::lock_guard lock(lane.guard);
    if(lane.tasks.empty()) return false;
    if(owner) { job=lane.tasks.back(); lane.tasks.pop_back(); }
    else { job=lane.tasks.front(); lane.tasks.pop_front(); }
    return true;
}

void run(unsigned team,bool skew,bool stealing,const std::string& placement,int repeat) {
    auto jobs=makeTasks(team,skew);
    std::vector<std::unique_ptr<Lane>> lanes;
    for(unsigned rank=0;rank<team;++rank) lanes.push_back(std::make_unique<Lane>());
    for(auto task:jobs) lanes[task.home]->tasks.push_back(task);
    std::vector<Measurement> stats(team);
    unsigned actual=0;
    Clock::time_point started,finish;

    #pragma omp parallel num_threads(team)
    {
        const unsigned rank=static_cast<unsigned>(omp_get_thread_num());
        #pragma omp single
        { actual=static_cast<unsigned>(omp_get_num_threads()); }
        auto& mine=stats[rank];
        mine.cpuBegin=sched_getcpu();
        mine.place=omp_get_place_num();
        for(unsigned i=0;i<Words;++i) lanes[rank]->memory[i]=word(rank,i);
        #pragma omp barrier
        #pragma omp single
        { started=Clock::now(); }
        while(actual==team) {
            Job job{};
            bool found=take(*lanes[rank],true,job);
            if(!found && stealing)
                for(unsigned shift=1;shift<team && !found;++shift)
                    found=take(*lanes[(rank+shift)%team],false,job);
            if(!found) break;
            ++mine.done[job.id];
            ++mine.tasks;
            mine.stolen+=job.home!=rank;
            mine.work+=job.effort;
            mine.hash+=compute(job,[&](unsigned i){return lanes[job.home]->memory[i];});
        }
        mine.cpuEnd=sched_getcpu();
        #pragma omp barrier
        #pragma omp single
        { finish=Clock::now(); }
    }
    if(actual!=team) throw std::runtime_error("team size mismatch");
    std::array<int,Jobs> done{};
    uint64_t got=0,want=0;
    unsigned operations=0,expectedOps=0;
    for(const auto& stat:stats) {
        got+=stat.hash;
        operations+=stat.work;
        for(unsigned j=0;j<Jobs;++j) done[j]+=stat.done[j];
    }
    for(const auto& job:jobs) {
        want+=compute(job,[&](unsigned i){return word(job.home,i);});
        expectedOps+=job.effort;
    }
    if(got!=want || operations!=expectedOps ||
       !std::all_of(done.begin(),done.end(),[](int n){return n==1;}))
        throw std::runtime_error("checksum, work or exact-once invariant failed");
    if(!stealing && std::any_of(stats.begin(),stats.end(),[](auto& s){return s.stolen!=0;}))
        throw std::runtime_error("static worker executed foreign task");
    if(repeat<0) return;
    const auto ns=std::chrono::duration_cast<std::chrono::nanoseconds>(finish-started).count();
    for(unsigned rank=0;rank<team;++rank) {
        const auto& s=stats[rank];
        std::cout<<placement<<','<<team<<','<<(skew?"skew":"balanced")<<','
                 <<(stealing?"steal":"static")<<','<<repeat<<','<<rank<<','
                 <<s.cpuBegin<<','<<s.cpuEnd<<','<<s.place<<','<<s.tasks<<','
                 <<s.stolen<<','<<s.work<<','<<ns<<','<<got<<'\n';
    }
}

int main(int argc,char** argv) try {
    if(argc!=2 || (std::string(argv[1])!="close" && std::string(argv[1])!="spread")) return 2;
    omp_set_dynamic(0);
    std::cout<<"placement,workers,layout,policy,trial,rank,cpu_begin,cpu_end,place,tasks,stolen,work,ns,checksum\n";
    for(unsigned team:{1,2,4}) for(bool skew:{false,true}) {
        for(bool steal:{false,true}) run(team,skew,steal,argv[1],-1);
        for(int rep=0;rep<3;++rep) for(int order=0;order<2;++order)
            run(team,skew,(rep+order)%2!=0,argv[1],rep);
    }
} catch(const std::exception& error) {
    std::cerr<<error.what()<<'\n';
    return 1;
}
