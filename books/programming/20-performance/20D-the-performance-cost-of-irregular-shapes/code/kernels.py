import triton
import triton.language as tl


@triton.jit
def regular(x, y, width: tl.constexpr, block: tl.constexpr, padded: tl.constexpr):
    row = tl.program_id(0)
    lane = tl.arange(0, block)
    if padded:
        values = tl.load(x + row * block + lane)
    else:
        values = tl.load(x + row * width + lane, lane < width, other=0.0)
    tl.store(y + row, tl.sum(values, axis=0))


@triton.jit
def segment(x, row, width: tl.constexpr, bit: tl.constexpr):
    size: tl.constexpr = 1 << bit
    if width & size:
        start: tl.constexpr = width & ~((size << 1) - 1)
        lane = tl.arange(0, size)
        values = tl.load(x + row * width + start + lane)
        return tl.sum(values, axis=0)
    return tl.full((), 0.0, tl.float32)


@triton.jit
def specialized(x, y, width: tl.constexpr, bits: tl.constexpr):
    row = tl.program_id(0)
    total = tl.full((), 0.0, tl.float32)
    for bit in tl.static_range(0, bits):
        total += segment(x, row, width, bit)
    tl.store(y + row, total)
