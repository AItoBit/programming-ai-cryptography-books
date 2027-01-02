@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (32767,), "float32")
    B = T.match_buffer(b, (32767,), "float32")
    C = T.match_buffer(c, (32767,), "float32")
    for i in range(16383):
        for j in T.vectorized(2):
            C[i * 2 + j] = T.abs(A[i * 2 + j] - B[i * 2 + j])
    for j in range(1):
        C[32766 + j] = T.abs(A[32766 + j] - B[32766 + j])
