let worst: UInt64 = 2_000_000 * (3 * 4095 + 1)
precondition(worst == 24_572_000_000)
precondition(UInt32(exactly: worst) == nil)
print(worst)
