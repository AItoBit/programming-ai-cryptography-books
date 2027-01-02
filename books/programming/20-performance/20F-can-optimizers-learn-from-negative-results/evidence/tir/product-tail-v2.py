@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (16385,), "float32")
    B = T.match_buffer(b, (16385,), "float32")
    C = T.match_buffer(c, (16385,), "float32")
    for i in range(8192):
        for j in T.vectorized(2):
            C[i * 2 + j] = A[i * 2 + j] * B[i * 2 + j]
    for j in range(1):
        C[16384 + j] = A[16384 + j] * B[16384 + j]
