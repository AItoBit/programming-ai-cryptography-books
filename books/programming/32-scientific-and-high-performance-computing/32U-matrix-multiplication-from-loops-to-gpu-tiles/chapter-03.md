# One output cell per GPU thread

The CPU code updates a small rectangle of output cells before moving to the
next one. On a GPU we can give that rectangle to a group of threads called
a block. Each thread owns one output cell and accumulates it from several
pairs of input tiles. The threads load those tiles together so that each
loaded value can contribute to several cells.

## From a block coordinate to a matrix coordinate

For tile width T, use T threads along each dimension of a block. The x
coordinate moves across columns and the y coordinate moves across rows.
Block (bx, by) starts at row by × T and column bx × T. A thread with local
coordinates (x, y) owns the cell at row by × T + y and column bx × T + x.
Each valid cell has exactly one owner, given by division and remainder
along each axis.

The grid has ceiling(n/T) columns of blocks and ceiling(m/T) rows of blocks.
For a 17-by-21 output with width 16, four blocks cover 32 rows and 32
columns. The bottom-right block owns row 16 and columns 16 through 20.
The extra threads still participate in cooperative loads and synchronization.

## Keep three bounds separate

At shared-axis offset s, thread (x, y) loads A at (row, s + x) and B at
(s + y, column). The two loads have different valid rectangles. A needs
row below m and s + x below k. B needs s + y below k and column below n.
For either load, write zero to the shared slot when its coordinate is
outside the input. Test the output's row and column only at the final store.

Take m = 17, k = 19, n = 21 and T = 16. In the last shared tile, s is 16.
Only lanes 0 through 2 represent real shared-axis terms. The other lanes
write zero. A thread at local row 8 in the bottom block cannot store a
valid output and cannot read its assigned row from A. It can still load
from B in earlier shared tiles. Another thread in its block may need
that value. Returning early on the output bounds would skip such work.

## Establish the two synchronization points

Each block shares two arrays. After all threads have written their assigned
slots, a block barrier lets threads safely read slots filled by their
neighbors. Then each thread adds the dot product of one shared row and
one shared column to its private sum. A second barrier prevents threads
that finish early from replacing slots needed by threads still reading
the current tile. Every thread in the block reaches both barriers on
every iteration.

For a valid output cell, each shared tile contributes T terms. The valid
terms coincide with a consecutive part of the ordinary dot product, and
each padded term is zero. As the shared offset advances by T, every term
of the original product appears once. Integer arithmetic lets the lab
compare results exactly for its bounded inputs. The CUDA guide and source
notes document the block barrier and the role of shared memory.

## Exercises and worked solutions

### 3.1 Size a rectangular grid

Find the grid for a 17-by-21 output and tile width 16. Find which cells
the last block may store. The solution is two blocks on each axis. The
last block starts at (16, 16), and its valid stores are (16, 16) through
(16, 20). The executable ceiling checks are in the host lab.

### 3.2 Make one padding error observable

Load positions two and three from a row containing 7, 9 and 11. With
zero-based positions, the first read returns 11. The second must return
zero before computing an address to dereference. The host lab checks
both cases using the same loader as the CUDA kernel.

### 3.3 Compare a full tile with three partial axes

Find two shapes that exercise all three bounds separately. Use
(16, 16, 16) for an aligned product and (17, 19, 21) to exercise all
three edges. The CUDA runner checks both against a direct CPU product.
The host simulation expands the phases into sequential loops and checks
729 positive shapes at width four. It can expose address and padding
errors. The CUDA runtime is needed to test the actual block execution.

~~~bash
g++ -std=c++17 -O2 -Wall -Wextra code/tile_host.cpp -o /tmp/tile-host
/tmp/tile-host
nvcc -std=c++17 -arch=sm_80 code/tiled.cu -o /tmp/tiled
/tmp/tiled
~~~

Run the commands from the volume directory. The example architecture
flag targets compute capability 8.0. Choose a supported target matching
your GPU when needed. Compare results before collecting timings. A kernel
that produces a wrong answer has no useful throughput for this task.
