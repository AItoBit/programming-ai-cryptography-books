def ratio(a, b, mode):
    if b == 0:
        return "undefined" if mode != 2 else "0"
    q = abs(a) // abs(b)
    opposite = (a < 0) != (b < 0)
    if opposite and mode == 1 and abs(a) % abs(b):
        q += 1
    return str(-q if opposite else q)

print("positive" + "\t" + ratio(7, 3, 2))
print("negative" + "\t" + ratio(-7, 3, 2))
print("negative-divisor" + "\t" + ratio(7, -3, 2))
print("two-negatives" + "\t" + ratio(-7, -3, 2))
print("exact" + "\t" + ratio(-6, 3, 2))
print("zero-numerator" + "\t" + ratio(0, 3, 2))
print("zero-divisor" + "\t" + ratio(1, 0, 2))
print("int-bound" + "\t" + ratio(-10000, 7, 2))
