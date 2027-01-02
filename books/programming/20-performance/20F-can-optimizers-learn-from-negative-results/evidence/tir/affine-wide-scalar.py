@T.prim_func
def main(a: T.handle, b: T.handle, c: T.handle):
    T.func_attr({"global_symbol": "main", "tirx.noalias": True})
    A = T.match_buffer(a, (262145,), "float32")
    B = T.match_buffer(b, (262145,), "float32")
    C = T.match_buffer(c, (262145,), "float32")
    for k in range(262145):
        C[k] = A[k] * T.float32(2) + B[k]
