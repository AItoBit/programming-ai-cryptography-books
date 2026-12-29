#pragma once

#ifdef __CUDACC__
#define TILE_INLINE __host__ __device__
#else
#define TILE_INLINE
#endif

TILE_INLINE constexpr int blocks_for(int extent, int width) {
    return extent / width + (extent % width != 0);
}

TILE_INLINE constexpr bool inside(int row, int column, int rows, int columns) {
    return row >= 0 && row < rows && column >= 0 && column < columns;
}

TILE_INLINE inline int load_or_zero(const int* matrix, int rows, int columns,
                                     int row, int column) {
    return inside(row, column, rows, columns) ? matrix[row * columns + column] : 0;
}

#undef TILE_INLINE
