@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (32767,), "float32")
    B = T.match_buffer(b, (32767,), "float32")
    C = T.match_buffer(c, (32767,), "float32")
    for i in range(4095):
        for j in T.vectorized(8):
            C[i * 8 + j] = T.abs(A[i * 8 + j] - B[i * 8 + j])
    for j in range(7):
        C[32760 + j] = T.abs(A[32760 + j] - B[32760 + j])
