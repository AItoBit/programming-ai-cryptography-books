"""Collect a complete device-event trace on one GPU. Redirect stdout to a CSV."""
import ctypes
import csv
import math
import os
import random
import sys

import torch
import triton
from triton_kernel import CONFIGS, SHAPES, row_sum


def identity():
    # PyTorch creates the current driver context before this query.
    torch.cuda.init()
    driver = ctypes.CDLL("libcuda.so.1")
    device, version = ctypes.c_int(), ctypes.c_int()
    uuid = (ctypes.c_ubyte * 16)()
    for status in (
        driver.cuCtxGetDevice(ctypes.byref(device)),
        driver.cuDriverGetVersion(ctypes.byref(version)),
    ):
        if status:
            raise RuntimeError(f"driver metadata query returned {status}")
    status = driver.cuDeviceGetUuid_v2(ctypes.byref(uuid), device)
    if status:
        raise RuntimeError(f"GPU UUID query returned {status}")
    props = torch.cuda.get_device_properties(0)
    return props.name, f"sm_{props.major}{props.minor}", bytes(uuid).hex(), version.value


def collect(writer, run, rows, cols, gpu, arch, uuid, driver):
    r, c = torch.arange(rows)[:, None], torch.arange(cols)[None, :]
    host = ((r * 17 + c * 13) % 23 - 11).to(torch.float32)
    expected = host.to(torch.int32).sum(dim=1)
    x = host.to(device="cuda:0")
    y = torch.empty(rows, device="cuda:0", dtype=torch.float32)

    def launch(cfg):
        _, block, warps = cfg
        row_sum[(rows,)](x, y, cols, block, num_warps=warps)

    for cfg in CONFIGS:
        launch(cfg)
        if not torch.equal(y.cpu(), expected.to(torch.float32)):
            raise RuntimeError(f"reference mismatch for {cfg[0]}")
        for _ in range(10):
            launch(cfg)
    torch.cuda.synchronize()
    rng = random.Random(20)
    toolchain = f"triton-{triton.__version__}/torch-{torch.__version__}/cuda-{torch.version.cuda}"
    start, end = torch.cuda.Event(enable_timing=True), torch.cuda.Event(enable_timing=True)
    for phase, count in (("tune", 5), ("confirm", 9)):
        for rep in range(1, count + 1):
            order = list(CONFIGS)
            rng.shuffle(order)
            for cfg in order:
                start.record()
                for _ in range(20):
                    launch(cfg)
                end.record()
                end.synchronize()
                ms = start.elapsed_time(end) / 20
                if not math.isfinite(ms) or ms <= 0:
                    raise RuntimeError("invalid device event duration")
                writer.writerow(("gpu", "triton", gpu, arch, uuid, toolchain, driver, run,
                                 rows, cols, cfg[0], phase, rep, 20, ms))


def main():
    if len(sys.argv) != 2 or not sys.argv[1]:
        raise SystemExit("usage: triton_bench.py RUN_ID")
    if os.environ.get("TRITON_INTERPRET") == "1":
        raise SystemExit("Disable Triton interpreter mode for device timing.")
    if not torch.cuda.is_available():
        raise SystemExit("No CUDA GPU available")
    torch.cuda.set_device(0)
    # Establish a primary context even on PyTorch versions with lazy context creation.
    torch.empty(1, device="cuda:0")
    machine = identity()
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow("mode backend gpu arch device toolchain driver run rows cols config phase rep launches ms".split())
    for shape in SHAPES:
        collect(writer, sys.argv[1], *shape, *machine)


if __name__ == "__main__":
    main()
