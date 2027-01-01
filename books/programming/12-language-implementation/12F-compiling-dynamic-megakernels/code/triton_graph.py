import csv
import hashlib
import json
from pathlib import Path
import sys

import triton
import triton.language as tl
from triton.backends.compiler import GPUTarget
from triton.compiler import ASTSource
from graph import ROOT, MASK, levels, oracle


@triton.jit
def staged(OUT, ORDER, OFFSETS, PARENTS, width, first, BLOCK: tl.constexpr):
    col = tl.program_id(0) * BLOCK + tl.arange(0, BLOCK)
    row = tl.load(ORDER + first + tl.program_id(1))
    x = 17 * row + col
    start = tl.load(OFFSETS + row)
    end = tl.load(OFFSETS + row + 1)
    for j in range(start, end):
        pred = tl.load(PARENTS + j)
        x += tl.load(OUT + pred * width + col, col < width, 0)
    tl.store(OUT + row * width + col, x, col < width)


@triton.jit
def resident(OUT, ORDER, OFFSETS, PARENTS, width, tasks, BLOCK: tl.constexpr):
    col = tl.program_id(0) * BLOCK + tl.arange(0, BLOCK)
    for q in range(tasks):
        row = tl.load(ORDER + q)
        x = 17 * row + col
        start = tl.load(OFFSETS + row)
        end = tl.load(OFFSETS + row + 1)
        for j in range(start, end):
            pred = tl.load(PARENTS + j)
            x += tl.load(OUT + pred * width + col, col < width, 0)
        tl.store(OUT + row * width + col, x, col < width)


def offline(output):
    print(f"Triton {triton.__version__}; offline only")
    for arch in (80, 90):
        for function, param in ((staged, "first"), (resident, "tasks")):
            source = ASTSource(function, signature={
                "OUT": "*i32", "ORDER": "*i32", "OFFSETS": "*i32", "PARENTS": "*i32",
                "width": "i32", param: "i32", "BLOCK": "constexpr"}, constexprs={"BLOCK": 128})
            k = triton.compile(source, target=GPUTarget("cuda", arch, 32), options={"num_warps": 4})
            stem = f"{function.__name__}-sm{arch}"
            (output / f"{stem}.ptx").write_text(k.asm["ptx"])
            cubin = k.asm["cubin"]
            assert cubin.startswith(b"\x7fELF")
            print(stem, len(cubin), hashlib.sha256(cubin).hexdigest())


def device():
    import torch
    if not torch.cuda.is_available():
        raise SystemExit("CUDA device unavailable")
    print(f"{torch.cuda.get_device_name(0)} capability={torch.cuda.get_device_capability(0)} "
          f"torch={torch.__version__} runtime={torch.version.cuda} triton={triton.__version__}", file=sys.stderr)
    records = csv.writer(sys.stdout)
    records.writerow(["graph", "width", "levels", "pair", "first", "staged_us", "persistent_us"])
    for g in json.loads((ROOT / "data/graphs.json").read_text()):
        deps, width = g["deps"], g["width"]
        groups = levels(deps)
        offsets = [0]
        for ps in deps:
            offsets.append(offsets[-1] + len(ps))
        vectors = [[i for group in groups for i in group], offsets, [p for ps in deps for p in ps] or [0]]
        order, starts, parents = [torch.tensor(v, dtype=torch.int32, device="cuda") for v in vectors]
        out = torch.empty((len(deps),width), dtype=torch.int32, device="cuda")
        expected = [oracle(deps, col) for col in range(width)]
        blocks = triton.cdiv(width, 128)
        def sample(persistent):
            start, end = torch.cuda.Event(enable_timing=True), torch.cuda.Event(enable_timing=True)
            start.record()
            if persistent:
                resident[(blocks,)](out, order, starts, parents, width, len(deps), 128)
            else:
                first = 0
                for group in groups:
                    staged[(blocks, len(group))](out, order, starts, parents, width, first, 128)
                    first += len(group)
            end.record()
            end.synchronize()
            elapsed = start.elapsed_time(end) * 1000
            got = out.cpu().tolist()
            assert all((got[i][col] & MASK) == expected[col][i]
                       for i in range(len(deps)) for col in range(width))
            return elapsed
        sample(False)
        sample(True)
        for i in range(9):
            if i % 2:
                p, s = sample(True), sample(False)
            else:
                s, p = sample(False), sample(True)
            records.writerow([g["name"], width, len(groups), i, "persistent" if i % 2 else "staged", s, p])


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "offline":
        offline(Path(sys.argv[2]))
    elif sys.argv[1:] == ["device"]:
        device()
    else:
        raise SystemExit("use: triton_graph.py offline DIR | device")
