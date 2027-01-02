import triton as tr
import triton.language as tl


@tr.jit
def row_sum(input, output, width: tl.constexpr, block: tl.constexpr):
    row = tl.program_id(0)
    lane = tl.arange(0, block)
    partial = tl.full((block,), 0, tl.float32)
    for start in range(0, width, block):
        col = start + lane
        partial += tl.load(input + row * width + col, col < width, other=0)
    tl.store(output + row, tl.sum(partial, 0))


SHAPES = ((257, 1023), (512, 4096), (509, 4097))
CONFIGS = [(f"t{block}w{warps}", block, warps)
           for block in (128, 256, 512) for warps in (4, 8)]
