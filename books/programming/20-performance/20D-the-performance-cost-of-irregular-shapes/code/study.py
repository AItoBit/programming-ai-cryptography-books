import argparse
import csv
import hashlib
from pathlib import Path
from statistics import median
import sys

import numpy as np
import triton
from triton.backends.compiler import GPUTarget
from triton.compiler import ASTSource

from kernels import regular, specialized

ROOT = Path(__file__).resolve().parent.parent
VARIANTS = ("pad", "mask", "split")


def register_shapes(path):
    cases = []
    with path.open() as handle:
        for row in csv.DictReader(handle):
            rows = int(row["rows"])
            width = int(row["width"])
            if not 1 <= rows <= 65535 or not 1 <= width <= 4096:
                raise ValueError("shape out of domain")
            if row["cohort"] not in {"control", "heldout"}:
                raise ValueError("unknown cohort")
            cases.append((row["cohort"], rows, width))
    if not cases or len(cases) != len(set(cases)):
        raise ValueError("empty or duplicate cases")
    return cases


def segments(width):
    return [(width & ~((size << 1) - 1), size)
            for size in (1 << bit for bit in range(width.bit_length() - 1, -1, -1))
            if width & size]


def validate_geometry():
    for width in range(1, 4097):
        spans = segments(width)
        cursor = 0
        for start, size in spans:
            assert start == cursor
            assert size & (size - 1) == 0
            cursor += size
        assert cursor == width
        block = triton.next_power_of_2(width)
        assert block >= width and 2 * width > block
    assert segments(65) == [(0, 64), (64, 1)]
    assert segments(130) == [(0, 128), (128, 2)]
    assert segments(7) == [(0, 4), (4, 2), (6, 1)]
    print("Geometry validated for all widths 1 through 4096.")


def kernel_record(name, width):
    block = triton.next_power_of_2(width)
    if name == "split":
        return specialized, {"width": width, "bits": width.bit_length()}
    return regular, {"width": width, "block": block, "padded": name == "pad"}


def offline(cases):
    seen = set()
    count = 0
    for arch in (80, 90):
        for _, _, width in cases:
            for name in VARIANTS:
                if (arch, width, name) in seen:
                    continue
                seen.add((arch, width, name))
                kernel, constants = kernel_record(name, width)
                sig = {"x": "*fp32", "y": "*fp32", **dict.fromkeys(constants, "constexpr")}
                source = ASTSource(kernel, signature=sig, constexprs=constants)
                result = triton.compile(source, target=GPUTarget("cuda", arch, 32),
                                        options={"num_warps": 4})
                blob = result.asm["cubin"]
                assert blob.startswith(b"\x7fELF")
                print(f"sm{arch},{width},{name},{len(blob)},{hashlib.sha256(blob).hexdigest()}")
                count += 1
    print(f"Offline compiler produced {count} verified ELF headers; no launches in this phase.")


def execute(mode, cases, destination):
    import torch

    device = "cuda" if mode == "device" else "cpu"
    if mode == "device":
        if not torch.cuda.is_available():
            raise RuntimeError("authorized CUDA device required")
        print(f"{torch.cuda.get_device_properties(0)}; torch {torch.__version__}", file=sys.stderr)
    rows_written = 0
    with destination.open("w") as output:
        trace = csv.writer(output, lineterminator="\n")
        trace.writerow(["mode", "cohort", "rows", "width", "variant", "repetition",
                        "elapsed_ns", "predicted_slots", "logical_values"])
        for cohort, rows, width in cases:
            source = (np.arange(rows * width, dtype=np.int64).reshape(rows, width) % 13 - 6) / 8
            expected = torch.tensor(source.sum(axis=1), dtype=torch.float32, device=device)
            source = torch.tensor(source, dtype=torch.float32, device=device)
            block = triton.next_power_of_2(width)
            padded = torch.zeros((rows, block), dtype=torch.float32, device=device)
            padded[:, :width] = source
            result = torch.empty(rows + 2, dtype=torch.float32, device=device)

            def validate(name, rep, elapsed=None):
                error = (result[1:-1] - expected).abs()
                assert torch.isfinite(error).all() and error.max().item() == 0
                assert result[0].item() == 123 and result[-1].item() == 123
                slots = width if name == "split" else block
                trace.writerow([mode, cohort, rows, width, name, rep,
                                "" if elapsed is None else round(elapsed, 3),
                                rows * slots, rows * width])

            def launch(name):
                kernel, constants = kernel_record(name, width)
                data = padded if name == "pad" else source
                kernel[(rows,)](data, result[1:-1], **constants, num_warps=4)

            for name in VARIANTS:
                result.fill_(123.0)
                launch(name)
                validate(name, 0)
                rows_written += 1
            if mode == "device":
                for group in range(7):
                    for name in (*VARIANTS[group % 3:], *VARIANTS[:group % 3]):
                        result.fill_(123.0)
                        begin, end = torch.cuda.Event(enable_timing=True), torch.cuda.Event(enable_timing=True)
                        begin.record()
                        launch(name)
                        end.record()
                        end.synchronize()
                        ns = begin.elapsed_time(end) * 1e6
                        assert ns > 0
                        validate(name, group + 1, ns)
                        rows_written += 1
    print(f"{mode}: {rows_written} rows, exact sums and both guard cells; torch {torch.__version__}.")


def report(path):
    groups = {}
    with path.open() as trace:
        for row in csv.DictReader(trace):
            if row["mode"] != "device":
                raise ValueError("device report refuses interpreter or simulated traces")
            if row["repetition"] == "0":
                continue
            key = row["cohort"], row["rows"], row["width"], row["variant"]
            groups.setdefault(key, []).append(float(row["elapsed_ns"]))
    if not groups or any(len(x) != 7 or min(x) <= 0 for x in groups.values()):
        raise ValueError("incomplete or invalid device trace")
    for key, samples in sorted(groups.items()):
        print(*key, min(samples), median(samples), max(samples), sep=",")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("mode", choices=["geometry", "compile", "interpreter", "device", "report"])
    p.add_argument("trace", nargs="?", type=Path)
    a = p.parse_args()
    if a.mode == "geometry":
        validate_geometry()
    elif a.mode == "compile":
        offline(register_shapes(ROOT / "data/shapes.csv"))
    elif a.mode == "report":
        report(a.trace)
    else:
        execute(a.mode, register_shapes(ROOT / "data/shapes.csv"), a.trace)
