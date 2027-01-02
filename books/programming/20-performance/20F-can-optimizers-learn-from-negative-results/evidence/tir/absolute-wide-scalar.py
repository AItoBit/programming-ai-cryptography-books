@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (32767,), "float32")
    B = T.match_buffer(b, (32767,), "float32")
    C = T.match_buffer(c, (32767,), "float32")
    for k in range(32767):
        C[k] = T.abs(A[k] - B[k])
