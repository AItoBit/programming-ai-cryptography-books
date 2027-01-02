@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (16385,), "float32")
    B = T.match_buffer(b, (16385,), "float32")
    C = T.match_buffer(c, (16385,), "float32")
    for k in range(16385):
        C[k] = A[k] * B[k]
