// Jacobi on horizontal slabs. All solver traffic is explicit and counted.
#include <mpi.h>
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdlib>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <set>
#include <stdexcept>
#include <string>
#include <vector>

using Vec = std::vector<double>;
using Count = unsigned long long;
static_assert(sizeof(double) == 8 && std::numeric_limits<double>::is_iec559,
              "Binary64 doubles required");
constexpr int period = 8;
constexpr double tolerance = 1e-8;

struct Traffic {
    Count messages = 0, bytes = 0;
    void sent(int n) { ++messages; bytes += sizeof(double) * Count(n); }
};
struct Stats {
    Traffic halo, check, reduction;
    Count updates = 0;
    int steps = 0;
    double residual = 0, seconds = 0;
};

int names(int p) {
    char name[MPI_MAX_PROCESSOR_NAME] = {};
    int length;
    MPI_Get_processor_name(name, &length);
    std::vector<char> all(p * MPI_MAX_PROCESSOR_NAME);
    MPI_Allgather(name, MPI_MAX_PROCESSOR_NAME, MPI_CHAR, all.data(),
                  MPI_MAX_PROCESSOR_NAME, MPI_CHAR, MPI_COMM_WORLD);
    std::set<std::string> unique;
    for (int k = 0; k < p; ++k)
        unique.emplace(all.data() + k * MPI_MAX_PROCESSOR_NAME);
    return int(unique.size());
}

// The max travels up a binary tree and the result travels back down.
// Using explicit sends makes the algorithmic payload count unambiguous.
double tree_max(double x, int rank, int p, Traffic &t) {
    const int left = 2*rank + 1, parent = (rank-1)/2;
    for (int child = left; child < std::min(p,left+2); ++child) {
        double y;
        MPI_Recv(&y,1,MPI_DOUBLE,child,20,MPI_COMM_WORLD,MPI_STATUS_IGNORE);
        x = std::max(x,y);
    }
    if (rank) {
        MPI_Send(&x,1,MPI_DOUBLE,parent,20,MPI_COMM_WORLD);
        t.sent(1);
        MPI_Recv(&x,1,MPI_DOUBLE,parent,21,MPI_COMM_WORLD,MPI_STATUS_IGNORE);
    }
    for (int child = left; child < std::min(p,left+2); ++child) {
        MPI_Send(&x,1,MPI_DOUBLE,child,21,MPI_COMM_WORLD);
        t.sent(1);
    }
    return x;
}

class Slab {
    int rank, p, H, W, stride, rows, start, s;
    Vec u, v, rhs;
    double scale;
    int height(int r) const { return H/p + (r < H%p); }
    int begin(int r) const { return r*(H/p) + std::min(r,H%p); }

    // Physical boundaries stay zero. The stride includes two zero columns.
    void exchange(int width, Traffic &counter) {
        MPI_Request req[4];
        int q = 0, n = width * stride;
        double *first = u.data() + s*stride;
        double *end = first + rows*stride;
        if (rank > 0)
            MPI_Irecv(first-n,n,MPI_DOUBLE,rank-1,11,MPI_COMM_WORLD,&req[q++]);
        if (rank+1 < p)
            MPI_Irecv(end,n,MPI_DOUBLE,rank+1,10,MPI_COMM_WORLD,&req[q++]);
        if (rank > 0) {
            MPI_Isend(first,n,MPI_DOUBLE,rank-1,10,MPI_COMM_WORLD,&req[q++]);
            counter.sent(n);
        }
        if (rank+1 < p) {
            MPI_Isend(end-n,n,MPI_DOUBLE,rank+1,11,MPI_COMM_WORLD,&req[q++]);
            counter.sent(n);
        }
        if (q) MPI_Waitall(q,req,MPI_STATUSES_IGNORE);
    }

    void advance(Stats &a) {
        exchange(s,a.halo);
        for (int j=1; j<=s; ++j) {
            const int remaining = s-j;
            const int lo = s - (rank > 0 ? remaining : 0);
            const int hi = s + rows + (rank+1 < p ? remaining : 0);
            for (int r=lo; r<hi; ++r) {
                const int end = r*stride+W;
                for (int k=r*stride+1; k<=end; ++k) {
                    const double sum = (u[k-stride]+u[k+stride])+(u[k-1]+u[k+1]);
                    v[k] = (rhs[k]+sum)/5.0;
                }
            }
            u.swap(v);
            a.updates += Count(hi-lo)*W;
            ++a.steps;
        }
    }

    double measure(Stats &a) {
        exchange(1,a.check);
        double norm = 0;
        for (int r=s; r<s+rows; ++r)
            for (int k=r*stride+1; k<=r*stride+W; ++k) {
                const double sum = (u[k-stride]+u[k+stride])+(u[k-1]+u[k+1]);
                double e = std::abs(rhs[k]-(5*u[k]-sum));
                if (!std::isfinite(e)) e = std::numeric_limits<double>::infinity();
                norm = std::max(norm,e);
            }
        return tree_max(norm,rank,p,a.reduction)/scale;
    }

public:
    Slab(int id, int count, int h, int w, int depth) :
        rank(id), p(count), H(h), W(w), stride(W+2), rows(height(rank)),
        start(begin(rank)), s(depth), u((rows+2*s)*stride), v(u.size()), rhs(u.size()) {
        double mx = 0;
        for (int r=0; r<rows+2*s; ++r) {
            const int i = start+r-s;
            if (i<0 || i>=H) continue;
            for (int j=0; j<W; ++j) {
                double b = 1.0 + ((17LL*i+13LL*j)%31)/32.0;
                rhs[r*stride+j+1] = b;
                if (s<=r && r<s+rows) mx = std::max(mx,b);
            }
        }
        MPI_Allreduce(&mx,&scale,1,MPI_DOUBLE,MPI_MAX,MPI_COMM_WORLD);
    }

    Stats solve() {
        Stats a;
        MPI_Barrier(MPI_COMM_WORLD);
        double t0 = MPI_Wtime();
        do {
            for (int j=0; j<period; j+=s) advance(a);
            a.residual = measure(a);
            if (a.steps >= 4096 || !std::isfinite(a.residual))
                throw std::runtime_error("convergence failure");
        } while (a.residual > tolerance);
        double elapsed = MPI_Wtime()-t0;
        // Reporting, statistics and optional solution export are untimed.
        MPI_Reduce(&elapsed,&a.seconds,1,MPI_DOUBLE,MPI_MAX,0,MPI_COMM_WORLD);
        Count local[] = {a.halo.messages,a.halo.bytes,a.check.messages,a.check.bytes,
                         a.reduction.messages,a.reduction.bytes,a.updates}, sum[7] = {};
        MPI_Reduce(local,sum,7,MPI_UNSIGNED_LONG_LONG,MPI_SUM,0,MPI_COMM_WORLD);
        a.halo = {sum[0],sum[1]}; a.check = {sum[2],sum[3]};
        a.reduction = {sum[4],sum[5]}; a.updates = sum[6];
        return a;
    }

    void dump(const std::string &prefix) const {
        std::vector<int> counts(p), displs(p);
        for (int i=0; i<p; ++i) {
            counts[i] = height(i)*stride;
            displs[i] = begin(i)*stride;
        }
        Vec all(rank ? 0 : H*stride);
        MPI_Gatherv(u.data()+s*stride,rows*stride,MPI_DOUBLE,all.data(),
                    counts.data(),displs.data(),MPI_DOUBLE,0,MPI_COMM_WORLD);
        if (!rank) {
            std::ofstream out(prefix+"."+std::to_string(s)+".txt");
            out.exceptions(std::ios::badbit | std::ios::failbit);
            out << std::setprecision(17);
            for (int i=0; i<H; ++i)
                for (int j=1; j<=W; ++j)
                    out << all[i*stride+j] << (j==W ? '\n' : ' ');
            out.close();
        }
    }
};

int positive(const char *arg) {
    std::string str(arg);
    std::size_t pos;
    int n = std::stoi(str,&pos);
    if (pos!=str.size() || n<=0 || n>10000000)
        throw std::runtime_error("expected an integer in [1,10000000]");
    return n;
}

int main(int argc, char **argv) {
    MPI_Init(&argc,&argv);
    int rank,p;
    MPI_Comm_rank(MPI_COMM_WORLD,&rank);
    MPI_Comm_size(MPI_COMM_WORLD,&p);
    try {
        if (argc!=4 && argc!=5)
            throw std::runtime_error("usage: solver ROWS COLS REPEATS [DUMP_PREFIX]");
        const int h=positive(argv[1]), w=positive(argv[2]), trials=positive(argv[3]);
        if (h/p<8 || (h+16LL)*(w+2)>std::numeric_limits<int>::max())
            throw std::runtime_error("need at least 8 rows per rank and 32-bit array indices");
        const int hosts = names(p);
        if (!rank)
            std::cout << "ranks,hosts,rows,cols,trial,order,s,iterations,checks,halo_msgs,"
                         "halo_bytes,check_msgs,check_bytes,reduce_msgs,reduce_bytes,"
                         "messages,bytes,updates,residual,seconds\n" << std::setprecision(17);
        // A balanced four-treatment design. Trial zero is an unrecorded warm-up.
        constexpr int design[4][4] = {{1,2,8,4},{2,4,1,8},{4,8,2,1},{8,1,4,2}};
        for (int t=0; t<=trials; ++t) {
            double ref = -1;
            int steps = -1;
            for (int order=0; order<4; ++order) {
                const int s = design[(t+3)%4][order];
                Slab slab(rank,p,h,w,s);
                auto a = slab.solve();
                if (order && (ref!=a.residual || steps!=a.steps))
                    throw std::runtime_error("final residual or step count differs");
                ref = a.residual; steps = a.steps;
                if (t==1 && argc==5) slab.dump(argv[4]);
                if (rank || !t) continue;
                auto b=a.halo, c=a.check, d=a.reduction;
                std::cout << p << ',' << hosts << ',' << h << ',' << w << ',' << t
                          << ',' << order+1 << ',' << s << ',' << a.steps << ','
                          << a.steps/period << ',' << b.messages << ',' << b.bytes
                          << ',' << c.messages << ',' << c.bytes << ',' << d.messages
                          << ',' << d.bytes << ',' << b.messages+c.messages+d.messages
                          << ',' << b.bytes+c.bytes+d.bytes << ',' << a.updates
                          << ',' << a.residual << ',' << a.seconds << std::endl;
            }
        }
    } catch (const std::exception &e) {
        if (!rank) std::cerr << e.what() << '\n';
        MPI_Abort(MPI_COMM_WORLD,1);
    }
    MPI_Finalize();
    return 0;
}
