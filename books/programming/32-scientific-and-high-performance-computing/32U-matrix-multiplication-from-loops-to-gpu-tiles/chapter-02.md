# A matrix in one buffer

In Chapter 1 we used a list of rows. That representation was convenient for
checking the arithmetic. In C++ we can use a single vector to place every row
immediately after the one before it. This lets us predict which changes in
the loop order will produce consecutive memory accesses. The same idea will
later help us decide what neighboring GPU threads should load.

## From coordinates to addresses

Suppose a matrix has n columns. Before row i there are exactly i complete
rows, each containing n entries. Skip those i × n entries and move j more
places to reach column j. The result is the element offset i × n + j. The
stride between corresponding entries in adjacent rows is n elements. To
express it in bytes, multiply by the size of one element.

For a two-by-four matrix filled in row order with the integers 7 through 14,
the entry at row 1, column 2 is at offset 6 and has value 13. If you
accidentally multiply the row index by the height, you obtain offset 4 and
read 11. Both addresses are inside the buffer. This is why a test that
checks only bounds cannot catch every indexing mistake.

A product of an m-by-k matrix A and a k-by-n matrix B involves three
separate strides. For the update of cell (i,j) using shared index p, A uses
i × k + p, B uses p × n + j, and C uses i × n + j. These offsets refer to
different buffers. In a square example a swapped stride can appear to
work, so use rectangular inputs to expose the error.

## Change what the innermost loop walks over

When p varies fastest, A traverses one row and B traverses one column.
Consecutive B accesses are n elements apart. Now move j into the innermost
loop. A stays fixed while B walks across a row and C walks across the
output row. The lab stores the fixed A entry in a local variable so that
the reuse is visible directly in the code.

The order of operations across cells has changed. Within each cell p is
still visited in ascending order, including across partial tiles. This gives
the same result for our bounded integers. The lab uses signed 64-bit
integers and requires the caller to keep each product and partial sum in
range. The small inputs used here satisfy that requirement. Arbitrary
inputs could violate it even if the final sum fits.

Consecutive offsets are an access pattern, not a measurement. Cache
capacity, tile shape, compiler decisions and data type affect elapsed
time. The lab tests arithmetic and indexing before introducing a benchmark.

## Endpoints without overflow

The natural exclusive endpoint of a tile is the smaller of the dimension
and the tile start plus the width. In machine arithmetic the addition
could overflow before the minimum is taken. Instead, compute the number
of elements left in the dimension, take the smaller of that number and
the width, and add that clipped length to the start. The sum is at most
the dimension. Advancing to that endpoint ensures progress for every
positive width. The lab rejects zero before entering the loop.

## Exercises and worked solutions

### 2.1 Detect a wrong stride

Store the two-by-four example in a vector. Predict the offset and value
at (1,2), then check them. The solution is `check_stride` in
`code/flat.cpp`. Multiplying the row index by four skips exactly one
row, then adding two gives offset six. Reading the vector yields 13.

### 2.2 Verify a loop interchange

Write an i-j-p reference and compare it with the blocked i-p-j code
for every shape with each dimension between one and five. Try widths
one, two, three and eight. The solution `compare_shapes` creates
values on both sides of zero and computes the reference without tile
endpoints. The four widths include one greater than every tested
dimension, so the reference checks clipped row, column and shared axes.

### 2.3 Stress the tile endpoint

Use the largest value of `std::size_t` as the width and multiply the
two matrices from Chapter 1. Also check that zero width raises an
exception. The solution `check_oversized_tile` expects the full
two-by-two result in row order. Each clipped first tile spans its entire
axis, so there is one tile on each axis and all six input entries in
each matrix remain addressable.

Run all three solutions from the volume directory.

~~~bash
g++ -std=c++17 -O2 -Wall -Wextra -pedantic code/flat.cpp -o /tmp/32u-flat
/tmp/32u-flat
~~~

The next step is to assign output cells to GPU threads and make the
synchronization and boundary rules explicit before timing any kernel.
