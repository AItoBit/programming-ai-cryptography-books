"""Integer matrix products for Chapter 1."""

def dimensions(matrix):
    if not matrix or not matrix[0]:
        raise ValueError("matrix dimensions must be positive")
    width = len(matrix[0])
    if any(len(row) != width for row in matrix):
        raise ValueError("matrix rows must have equal length")
    return len(matrix), width


def blocked(a, b, tile):
    """Block all three axes and clip the final block on each axis."""
    rows, inner = dimensions(a)
    b_rows, columns = dimensions(b)
    if inner != b_rows or tile <= 0:
        raise ValueError("incompatible shapes or nonpositive tile width")

    result = [[0] * columns for _ in range(rows)]
    for row_start in range(0, rows, tile):
        for column_start in range(0, columns, tile):
            for inner_start in range(0, inner, tile):
                for i in range(row_start, min(row_start + tile, rows)):
                    for j in range(column_start, min(column_start + tile, columns)):
                        for k in range(inner_start, min(inner_start + tile, inner)):
                            result[i][j] += a[i][k] * b[k][j]
    return result


def reference(a, b):
    rows, inner = dimensions(a)
    b_rows, columns = dimensions(b)
    if inner != b_rows:
        raise ValueError("incompatible shapes")
    return [
        [sum(a[i][k] * b[k][j] for k in range(inner)) for j in range(columns)]
        for i in range(rows)
    ]


def missing_term(a, b, tile):
    """Exercise 1. Model the error of discarding a partial inner block."""
    whole = len(a) // tile * tile
    partial = sum(a[k] * b[k] for k in range(whole))
    return sum(x * y for x, y in zip(a, b, strict=True)) - partial
