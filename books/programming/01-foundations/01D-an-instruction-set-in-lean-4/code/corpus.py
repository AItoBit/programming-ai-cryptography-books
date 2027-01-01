"""Generate fixed exercises and a reproducible bounded comparison corpus."""
from random import Random

SEED = 20270101


def encode(op, r=0, arg=0):
    return (op << 12) | (r << 10) | arg


def cases():
    yield "halt", 1, [0x7000], {}
    yield "no-fuel", 0, [0x7000], {}
    yield "missing-fetch", 1, [], {}
    yield "carry", 3, [0x4000, 0x3001, 0x7000], {}
    yield "same-register", 4, [0x0011, 0x6000, 0x1000, 0x7000], {17: 3, 18: 99}
    yield "stored-result", 4, [0x002a, 0x0411, 0x6100, 0x7000], {}
    yield "branch-zero", 2, [0x53ff, 0x7000], {}
    yield "branch-taken", 4, [0x0001, 0x5003, 0x8000, 0x7000], {}
    yield "branch-forever", 16, [0x0001, 0x5001], {}
    yield "invalid-target", 3, [0x0001, 0x53ff], {}
    yield ("sum-from-01u", 29,
           [0x0000,0x0420,0x0805,0x1d00,0x2300,0x3401,0x4800,0x5803,0x7000],
           dict(enumerate([3,1,4,1,5],32)))
    for raw in [0x1001, 0x2399, 0x4001, 0x6c01, 0x7001, 0x8000, 0xffff]:
        yield f"reject-{raw:x}", 2, [raw, 0x7000], {}
    rng = Random(SEED)
    for trial in range(256):
        words = []
        for _ in range(12):
            op = rng.randrange(7)
            r = rng.randrange(4)
            if op in (1,2,6):
                arg = rng.randrange(4) << 8
            elif op == 4:
                arg = 0
            elif op == 5:
                arg = rng.randrange(13)
            else:
                arg = rng.randrange(1024)
            words.append(encode(op, r, arg))
        words.append(0x7000)
        yield f"seed-{trial}", 32, words, {i:rng.randrange(65536) for i in range(4)}


if __name__ == "__main__":
    for name, fuel, words, memory in cases():
        print(",".join((name, str(fuel), ":".join(map(str, words)),
                        ":".join(f"{a}={v}" for a, v in memory.items()))))
