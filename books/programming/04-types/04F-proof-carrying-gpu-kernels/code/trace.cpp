#include "copy.cuh"
#include <algorithm>
#include <fstream>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

// Simulate coordinate arithmetic only. An invalid unmasked position is
// counted but never dereferenced.
int main() {
    std::ifstream input("data/shapes.csv");
    std::string line;
    if (!std::getline(input, line) || line != "split,rows,cols")
        throw std::runtime_error("missing or invalid shape file");
    std::cout << "split,rows,cols,writes,invalid_plain_lanes\n";
    unsigned shapes = 0;
    while (std::getline(input,line)) {
        std::replace(line.begin(), line.end(), ',', ' ');
        std::istringstream parser(line);
        std::string split, extra;
        unsigned h, w;
        if (!(parser >> split >> h >> w) || (parser >> extra) || !h || !w ||
            h > 4096 || w > 4096) throw std::runtime_error("invalid trace input");
        std::vector<unsigned> seen(h*w);
        unsigned invalid = 0;
        for (unsigned by=0; by*8<h; ++by) for (unsigned bx=0; bx*16<w; ++bx)
        for (unsigned y=0; y<8; ++y) for (unsigned x=0; x<16; ++x) {
            std::uint64_t index = 0, plain = 0;
            const unsigned r = 8*by+y, c = 16*bx+x;
            const bool inside = r<h && c<w;
            const bool live = access_cell<true>(h,w,by,bx,y,x,index);
            if (live != inside || !access_cell<false>(h,w,by,bx,y,x,plain))
                throw std::runtime_error("guard mismatch");
            if (!inside) { ++invalid; continue; }
            if (plain != index || index >= seen.size() || index / w != r || index % w != c)
                throw std::runtime_error("address mismatch");
            ++seen.at(index);
        }
        if (!std::all_of(seen.begin(), seen.end(), [](unsigned n){ return n == 1; }))
            throw std::runtime_error("duplicate or missing output");
        if ((invalid == 0) != (h%8 == 0 && w%16 == 0))
            throw std::runtime_error("plain-policy mismatch");
        std::cout << split << ',' << h << ',' << w << ',' << seen.size() << ',' << invalid << '\n';
        ++shapes;
    }
    if (!shapes) throw std::runtime_error("empty study");
}
