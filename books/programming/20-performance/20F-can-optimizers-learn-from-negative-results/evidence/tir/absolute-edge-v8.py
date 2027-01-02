@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (131073,), "float32")
    B = T.match_buffer(b, (131073,), "float32")
    C = T.match_buffer(c, (131073,), "float32")
    for i in range(16384):
        for j in T.vectorized(8):
            C[i * 8 + j] = T.abs(A[i * 8 + j] - B[i * 8 + j])
    for j in range(1):
        C[131072 + j] = T.abs(A[131072 + j] - B[131072 + j])
