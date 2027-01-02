@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (4096,), "float32")
    B = T.match_buffer(b, (4096,), "float32")
    C = T.match_buffer(c, (4096,), "float32")
    for i in range(2048):
        for j in T.vectorized(2):
            C[i * 2 + j] = A[i * 2 + j] + B[i * 2 + j]
    for j in range(0):
        C[4096 + j] = A[4096 + j] + B[4096 + j]
