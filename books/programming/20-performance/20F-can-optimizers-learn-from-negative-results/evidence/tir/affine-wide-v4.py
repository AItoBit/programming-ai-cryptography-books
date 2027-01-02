@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (262145,), "float32")
    B = T.match_buffer(b, (262145,), "float32")
    C = T.match_buffer(c, (262145,), "float32")
    for i in range(65536):
        for j in T.vectorized(4):
            C[i * 4 + j] = A[i * 4 + j] * T.float32(2) + B[i * 4 + j]
    for j in range(1):
        C[262144 + j] = A[262144 + j] * T.float32(2) + B[262144 + j]
