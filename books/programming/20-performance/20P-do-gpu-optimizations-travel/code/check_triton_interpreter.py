"""Run the actual Triton row_sum source in interpreter mode on the CPU."""
import os

if os.environ.get("TRITON_INTERPRET") != "1":
    raise SystemExit("Set TRITON_INTERPRET=1 before running this CPU-only test.")

import torch
import triton

from triton_kernel import CONFIGS, SHAPES, row_sum


def check_shape(rows, cols, block):
    values = ((17 * torch.arange(rows)[:, None] + 13 * torch.arange(cols)) % 23 - 11)
    expected = values.sum(dim=1).to(torch.float32)
    # Guard the end of the input so that an unmasked read changes the result.
    n = rows * cols
    source = torch.full((n + block,), 1009.0, dtype=torch.float32)
    source[:n].copy_(values.reshape(-1))
    destination = torch.full((rows + 2,), 7001.0, dtype=torch.float32)
    row_sum[(rows,)](source, destination[1:-1], cols, block)
    if not torch.equal(destination[1:-1], expected):
        raise AssertionError(f"row total mismatch: {rows=} {cols=} {block=}")
    if destination[0].item() != 7001 or destination[-1].item() != 7001:
        raise AssertionError(f"store outside row view: {rows=} {cols=} {block=}")


if __name__ == "__main__":
    torch.set_num_threads(1)
    blocks = sorted({block for _, block, _ in CONFIGS})
    shapes = ((3, 1), (3, 127), (3, 128), (3, 129), *SHAPES)
    print(f"Triton {triton.__version__}; Torch {torch.__version__}; CPU interpreter only")
    for rows, cols in shapes:
        for block in blocks:
            check_shape(rows, cols, block)
            print(f"{rows}x{cols} block={block}: exact row totals and output guards", flush=True)
    print(f"{len(shapes) * len(blocks)} shape/block pairs passed. No device timing or warp execution.")
