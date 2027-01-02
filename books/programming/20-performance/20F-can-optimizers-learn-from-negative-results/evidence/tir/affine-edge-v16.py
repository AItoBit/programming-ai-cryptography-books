@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (4097,), "float32")
    B = T.match_buffer(b, (4097,), "float32")
    C = T.match_buffer(c, (4097,), "float32")
    for i in range(256):
        for j in T.vectorized(16):
            C[i * 16 + j] = A[i * 16 + j] * T.float32(2) + B[i * 16 + j]
    for j in range(1):
        C[4096 + j] = A[4096 + j] * T.float32(2) + B[4096 + j]
