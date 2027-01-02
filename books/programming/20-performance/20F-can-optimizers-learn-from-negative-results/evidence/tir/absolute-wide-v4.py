@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (32767,), "float32")
    B = T.match_buffer(b, (32767,), "float32")
    C = T.match_buffer(c, (32767,), "float32")
    for i in range(8191):
        for j in T.vectorized(4):
            C[i * 4 + j] = T.abs(A[i * 4 + j] - B[i * 4 + j])
    for j in range(3):
        C[32764 + j] = T.abs(A[32764 + j] - B[32764 + j])
