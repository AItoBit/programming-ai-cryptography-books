set_option doc.verso true

/-!
# A product you can check by hand

A matrix product often sits between a program and its answer. A small
classifier, for example, assigns a score to each observation by multiplying
its features by a column of weights. If you process two observations at
once, put them in two rows. If you want two scores per observation, put
each set of weights in a different column. The output then has one row
per observation and one column per score.

You need only Python 3.10 or later, lists, and for-loops for this chapter.
We will compute an exact integer product before considering floating-point
arithmetic or parallel execution.

## Read a cell as a dot product

Let A have m rows and k columns, and let B have k rows and n columns.
The product C has m rows and n columns. To get cell C\[i,j\], take row i
from A and column j from B. Multiply their entries in matching positions
and add the results. The shared dimension k counts the terms in this
sum. A mismatch along that dimension makes the product undefined.

For A = \[\[1, 2, 3\], \[4, 5, 6\]\] and B = \[\[7, 8\], \[9, 10\], \[11, 12\]\],
the first cell is 1 × 7 + 2 × 9 + 3 × 11 = 58. For the cell immediately
to its right, keep the row and change the column. The result is
1 × 8 + 2 × 10 + 3 × 12 = 64. The second row gives 139 and 154.

## Split the work into tiles

Imagine processing at most two terms at a time. The shared index range
\[0, 3) splits into \[0, 2) and \[2, 3). The first tile contributes 25 to
the top-left cell. The second contributes 33. A loop that considers only
full tiles produces a plausible number, 25, while silently dropping the
last contribution.

The companion implementation groups the row and column axes as well.
On each axis it clips the tile's exclusive endpoint to the actual
dimension. With tile width t and a dimension of size d, the intervals
start at 0, t, 2t, and so on while the start remains below d. Each ends
at the smaller of its start plus t and d. Every valid index belongs to
exactly one interval because consecutive intervals meet at their
endpoints and the right endpoint is excluded.

This partition gives a correctness argument. For each output cell, its
row and column select exactly one pair of outer intervals. The inner
intervals then visit every shared index exactly once. The update adds
the corresponding product to a cell initialized to zero. After all
inner intervals, that cell contains the defining sum. This argument
uses exact arithmetic. A later chapter will explain why grouping and
reordering floating-point additions need a different comparison.

Both algorithms perform m × n × k multiplications. Tiling changes the
order of visits and leaves the arithmetic count unchanged. Python list
overhead can dominate any locality benefit in this version. A blocked
loop is useful here because it exposes the index boundaries we will
later map to an accelerator.

## Exercises and worked solutions

### 1. Recover the missing term

Compute the contribution a full-tiles-only loop drops for row \[1, 2, 3\]
and column \[7, 9, 11\] at width two. Implement the calculation.

The largest processed prefix has length floor(3/2) × 2 = 2.
Subtract the prefix sum from the full dot product. The difference is
58 − 25 = 33. See `missing_term` and its executable test.

```
assert missing_term([1, 2, 3], [7, 9, 11], 2) == 33
```

### 2. Multiply when the tile is larger than the matrix

Multiply the two matrices below at tile width eight. Predict the shape
and verify all entries.

The result has two rows and three columns. The first output row is the
first row of B minus twice its second row. The second is three times
the second row of B. Each axis uses one clipped interval.

```
a = [[1, -2], [0, 3]]
b = [[4, 1, 0], [2, -1, 5]]
assert blocked(a, b, 8) == [[0, 3, -10], [6, -3, 15]]
```

### 3. Write an independent comparison

Check every shape with m, k and n independently ranging from one to five
at widths 1, 2, 3 and 8. Include negative inputs.

The reference in `code/matrix.py` computes the entire dot product for
each cell before moving on. It has no tile boundaries and can therefore
catch errors in the blocked loop's endpoint arithmetic. The test suite
uses a fixed seed and labels each failed case with its shape and width.
That produces 500 reproducible comparisons. Run the complete solution
from the book directory with the following command.

```
python3 -m unittest discover -s code -v
```

The next chapter will represent the same matrices as flat arrays. That
representation will let us distinguish the number of operations from
the addresses those operations visit.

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

```
g++ -std=c++17 -O2 -Wall -Wextra -pedantic code/flat.cpp -o /tmp/32u-flat
/tmp/32u-flat
```

The next step is to assign output cells to GPU threads and make the
synchronization and boundary rules explicit before timing any kernel.
-/
