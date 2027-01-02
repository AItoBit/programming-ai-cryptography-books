@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (131072,), "float32")
    B = T.match_buffer(b, (131072,), "float32")
    C = T.match_buffer(c, (131072,), "float32")
    for i in range(8192):
        for j in T.vectorized(16):
            C[i * 16 + j] = A[i * 16 + j] + B[i * 16 + j]
    for j in range(0):
        C[131072 + j] = A[131072 + j] + B[131072 + j]
