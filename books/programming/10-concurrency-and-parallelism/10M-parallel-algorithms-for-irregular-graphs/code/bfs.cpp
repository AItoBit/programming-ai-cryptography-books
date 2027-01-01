#include <algorithm>
#include <atomic>
#include <chrono>
#include <cstdint>
#include <iostream>
#include <numeric>
#include <omp.h>
#include <queue>
#include <random>
#include <stdexcept>
#include <string>
#include <vector>

using Graph = std::vector<std::vector<int>>;
using Clock = std::chrono::steady_clock;

void link(Graph& graph,int a,int b) {
    graph.at(a).push_back(b);
    graph.at(b).push_back(a);
}

Graph star(int leaves) {
    Graph g(leaves+1);
    for (int i=1;i<=leaves;++i) link(g,0,i);
    return g;
}

Graph grid(int width,int height) {
    Graph g(width*height);
    for(int y=0;y<height;++y) for(int x=0;x<width;++x) {
        int p=y*width+x;
        if(x+1<width) link(g,p,p+1);
        if(y+1<height) link(g,p,p+width);
    }
    return g;
}

std::vector<int> serial(const Graph& g,int start) {
    std::vector<int> dist(g.size(),-1);
    std::queue<int> q;
    dist.at(start)=0;
    q.push(start);
    while(!q.empty()) {
        int v=q.front();
        q.pop();
        for(int u:g.at(v)) if(dist.at(u)<0) {
            dist[u]=dist[v]+1;
            q.push(u);
        }
    }
    return dist;
}

struct Level {
    std::size_t vertices, discovered;
    std::vector<std::size_t> edges;
    std::int64_t nanoseconds;
};
struct Search {
    std::vector<int> distance;
    std::vector<Level> levels;
    std::int64_t nanoseconds;
};

Search parallel(const Graph& g,int start,int workers,bool byEdge) {
    if(start<0 || std::size_t(start)>=g.size() || workers<1 || workers>16)
        throw std::invalid_argument("invalid source or worker count");
    const auto begin=Clock::now();
    std::vector<std::atomic<int>> dist(g.size());
    for(auto& d:dist) d.store(-1,std::memory_order_relaxed);
    dist[start].store(0,std::memory_order_relaxed);
    std::vector<int> frontier{start};
    std::vector<Level> levels;

    for(int depth=0;!frontier.empty();++depth) {
        const auto tick=Clock::now();
        std::vector<std::size_t> edgeOffsets;
        if(byEdge) {
            edgeOffsets.reserve(frontier.size()+1);
            edgeOffsets.push_back(0);
            for(int v:frontier) edgeOffsets.push_back(edgeOffsets.back()+g[v].size());
        }
        std::vector<std::vector<int>> next(workers);
        std::vector<std::size_t> examined(workers,0);
        int observedTeam=0;
        #pragma omp parallel num_threads(workers)
        {
            const auto rank=static_cast<std::size_t>(omp_get_thread_num());
            const auto team=static_cast<std::size_t>(omp_get_num_threads());
            #pragma omp single nowait
            { observedTeam=static_cast<int>(team); }

            auto visit=[&](int u) {
                ++examined[rank];
                int expected=-1;
                if(dist[u].compare_exchange_strong(expected,depth+1,std::memory_order_relaxed))
                    next[rank].push_back(u);
            };

            if(byEdge) {
                const auto number=edgeOffsets.back();
                auto first=number*rank/team, last=number*(rank+1)/team;
                if(first<last) {
                    std::size_t i=std::upper_bound(edgeOffsets.begin(),edgeOffsets.end(),first)
                                  -edgeOffsets.begin()-1;
                    for(auto e=first;e<last;++e) {
                        while(edgeOffsets[i+1]<=e) ++i;
                        visit(g[frontier[i]][e-edgeOffsets[i]]);
                    }
                }
            } else {
                auto first=frontier.size()*rank/team, last=frontier.size()*(rank+1)/team;
                for(auto i=first;i<last;++i)
                    for(int u:g[frontier[i]]) visit(u);
            }
        }
        if(observedTeam!=workers) throw std::runtime_error("OpenMP team size changed");
        const auto oldSize=frontier.size();
        frontier.clear();
        for(const auto& out:next) frontier.insert(frontier.end(),out.begin(),out.end());
        levels.push_back({oldSize,frontier.size(),std::move(examined),
            std::chrono::duration_cast<std::chrono::nanoseconds>(Clock::now()-tick).count()});
    }
    Search result;
    result.distance.reserve(g.size());
    for(auto& d:dist) result.distance.push_back(d.load(std::memory_order_relaxed));
    result.levels=std::move(levels);
    result.nanoseconds=std::chrono::duration_cast<std::chrono::nanoseconds>(Clock::now()-begin).count();
    return result;
}

void require(bool value,const char* problem) {
    if(!value) throw std::runtime_error(problem);
}

void exercise(const Graph& g,int source,int workers,bool edges) {
    const auto ref=serial(g,source);
    const auto candidate=parallel(g,source,workers,edges);
    require(ref==candidate.distance,"distance diverged");
    std::size_t visits=0, discovered=1, edgeScans=0, expectedEdges=0;
    for(std::size_t i=0;i<g.size();++i) if(ref[i]>=0) expectedEdges+=g[i].size();
    for(const auto& level:candidate.levels) {
        visits+=level.vertices;
        discovered+=level.discovered;
        edgeScans+=std::accumulate(level.edges.begin(),level.edges.end(),std::size_t{0});
        if(edges) {
            auto [lo,hi]=std::minmax_element(level.edges.begin(),level.edges.end());
            require(*hi-*lo<=1,"edge sharding not balanced");
        }
    }
    require(visits==discovered && edgeScans==expectedEdges,"work accounting diverged");
    require(visits==static_cast<std::size_t>(std::count_if(ref.begin(),ref.end(),[](int d){return d>=0;})),
            "wrong frontier cardinality");
}

int main() try {
    omp_set_dynamic(0);
    Graph small(5);
    link(small,0,1);
    link(small,1,2);
    link(small,0,1);
    link(small,2,2);
    require(serial(small,0)==std::vector<int>({0,1,2,-1,-1}),"disconnected fixture mismatch");
    require(serial(grid(3,2),0)==std::vector<int>({0,1,2,1,2,3}),"Manhattan fixture mismatch");
    require(serial(star(4),1)==std::vector<int>({1,0,2,2,2}),"leaf fixture mismatch");
    std::mt19937 random(1729);
    for(int count=0;count<48;++count) {
        Graph g(1+random()%31);
        for(std::size_t i=0;i<2*g.size();++i) link(g,random()%g.size(),random()%g.size());
        const int root=static_cast<int>(random()%g.size());
        for(bool byEdge:{false,true}) exercise(g,root,4,byEdge);
    }
    for(bool byEdge:{false,true}) {
        exercise(small,0,4,byEdge);
        exercise(grid(3,2),0,4,byEdge);
        exercise(star(4),1,4,byEdge);
        exercise(Graph(1),0,4,byEdge);
    }
    unsigned rejected=0;
    for(auto [root,workers]:{std::pair{-1,4},std::pair{5,4},std::pair{0,0}}) {
        try { parallel(small,root,workers,true); } catch(const std::invalid_argument&) { ++rejected; }
    }
    require(rejected==3,"invalid input accepted");
    std::cerr<<"104 parallel correctness cases and three negative inputs passed\n";
    std::cout<<"graph,policy,workers,trial,level,frontier,discovered,level_ns,run_ns,edge_counts\n";
    std::vector<std::pair<std::string,Graph>> graphs;
    graphs.emplace_back("star",star(32768));
    graphs.emplace_back("grid",grid(48,48));
    for(const auto& [name,g]:graphs) {
        const auto reference=serial(g,0);
        for(int workers:{1,4}) {
            for(bool byEdge:{false,true}) exercise(g,0,workers,byEdge);
            for(int rep=0;rep<5;++rep) for(int order=0;order<2;++order) {
                const bool edge=(rep+order)%2!=0;
                const auto result=parallel(g,0,workers,edge);
                require(reference==result.distance,"benchmark distance mismatch");
                for(std::size_t d=0;d<result.levels.size();++d) {
                    const auto& level=result.levels[d];
                    std::cout<<name<<','<<(edge?"edge":"vertex")<<','<<workers<<','<<rep<<','<<d<<','
                             <<level.vertices<<','<<level.discovered<<','<<level.nanoseconds<<','
                             <<result.nanoseconds<<',';
                    for(std::size_t i=0;i<level.edges.size();++i)
                        std::cout<<(i==0?"":"|")<<level.edges[i];
                    std::cout<<'\n';
                }
            }
        }
    }
} catch(const std::exception& error) {
    std::cerr<<error.what()<<'\n';
    return 1;
}
