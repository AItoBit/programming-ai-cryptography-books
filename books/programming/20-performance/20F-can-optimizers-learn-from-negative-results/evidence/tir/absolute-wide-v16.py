@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (32767,), "float32")
    B = T.match_buffer(b, (32767,), "float32")
    C = T.match_buffer(c, (32767,), "float32")
    for i in range(2047):
        for j in T.vectorized(16):
            C[i * 16 + j] = T.abs(A[i * 16 + j] - B[i * 16 + j])
    for j in range(15):
        C[32752 + j] = T.abs(A[32752 + j] - B[32752 + j])
