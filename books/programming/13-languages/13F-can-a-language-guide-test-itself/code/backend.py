def ratio(a, b, mode):
    if b == 0:
        return "undefined" if mode != 2 else "0"
    q = abs(a) // abs(b)
    opposite = (a < 0) != (b < 0)
    if opposite and mode == 1 and abs(a) % abs(b):
        q += 1
    return str(-q if opposite else q)
