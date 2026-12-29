"""Compile the complete Triton matrix without obtaining a GPU context."""
import argparse
import hashlib
from pathlib import Path

import triton
from triton.backends.compiler import GPUTarget
from triton.compiler import ASTSource
from triton_kernel import CONFIGS, SHAPES, row_sum


def compile_grid(output: Path):
    output.mkdir(parents=True, exist_ok=True)
    print(f"Triton {triton.__version__}; OFFLINE COMPILATION ONLY")
    for arch in (80, 90):
        for rows, width in SHAPES:
            for name, block, warps in CONFIGS:
                source = ASTSource(row_sum, signature={"input": "*fp32", "output": "*fp32", "width": "constexpr", "block": "constexpr"},
                                   constexprs={"width": width, "block": block})
                kernel = triton.compile(source, target=GPUTarget("cuda", arch, 32),
                                        options={"num_warps": warps})
                binary = kernel.asm["cubin"]
                if not binary.startswith(b"\x7fELF"):
                    raise ValueError("expected an ELF cubin")
                filename = f"sm{arch}-{rows}x{width}-{name}.cubin"
                (output / filename).write_bytes(binary)
                print(filename, len(binary), hashlib.sha256(binary).hexdigest(), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    compile_grid(parser.parse_args().directory)
