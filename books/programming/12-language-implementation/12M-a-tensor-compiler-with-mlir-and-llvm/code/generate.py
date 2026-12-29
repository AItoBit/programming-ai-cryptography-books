"""Emit two explicit tiled schedules alongside the named Linalg baseline."""
import argparse
from pathlib import Path

BASELINE = Path(__file__).with_name("baseline.mlir")


def blocked(name: str, tile: int, fuse_bias: bool) -> str:
    allocate = "  %tmp = memref.alloc(%m, %n) : memref<?x?xi64>\n" if not fuse_bias else ""
    epilogue = (
        """        %d = memref.load %bias[%j] : memref<?xi64>
        %v = arith.addi %product, %d : i64
        memref.store %v, %out[%i, %j] : memref<?x?xi64>"""
        if fuse_bias else "        memref.store %product, %tmp[%i, %j] : memref<?x?xi64>"
    )
    finish = """
  scf.for %r = %c0 to %m step %c1 {
    scf.for %c = %c0 to %n step %c1 {
      %p = memref.load %tmp[%r, %c] : memref<?x?xi64>
      %d = memref.load %bias[%c] : memref<?xi64>
      %v = arith.addi %p, %d : i64
      memref.store %v, %out[%r, %c] : memref<?x?xi64>
    }
  }
  memref.dealloc %tmp : memref<?x?xi64>
""" if not fuse_bias else "\n"
    return f"""func.func @{name}(%a: memref<?x?xi64>, %b: memref<?x?xi64>,
                    %bias: memref<?xi64>, %out: memref<?x?xi64>) attributes {{llvm.emit_c_interface}} {{
  %c0 = arith.constant 0 : index
  %c1 = arith.constant 1 : index
  %t = arith.constant {tile} : index
  %zero = arith.constant 0 : i64
  %m = memref.dim %a, %c0 : memref<?x?xi64>
  %k = memref.dim %a, %c1 : memref<?x?xi64>
  %n = memref.dim %b, %c1 : memref<?x?xi64>
{allocate}  scf.for %ii = %c0 to %m step %t {{
    %imax = arith.addi %ii, %t : index
    %ie = arith.minsi %imax, %m : index
    scf.for %jj = %c0 to %n step %t {{
      %jmax = arith.addi %jj, %t : index
      %je = arith.minsi %jmax, %n : index
      scf.for %i = %ii to %ie step %c1 {{
        scf.for %j = %jj to %je step %c1 {{
          %product = scf.for %kk = %c0 to %k step %t
              iter_args(%carry = %zero) -> (i64) {{
            %kmax = arith.addi %kk, %t : index
            %ke = arith.minsi %kmax, %k : index
            %partial = scf.for %p = %kk to %ke step %c1
                iter_args(%sum = %carry) -> (i64) {{
              %x = memref.load %a[%i, %p] : memref<?x?xi64>
              %y = memref.load %b[%p, %j] : memref<?x?xi64>
              %xy = arith.muli %x, %y : i64
              %next = arith.addi %sum, %xy : i64
              scf.yield %next : i64
            }}
            scf.yield %partial : i64
          }}
  {epilogue}
        }}
      }}
    }}
  }}{finish}  return
}}
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tile", type=int, default=2)
    args = parser.parse_args()
    if not 1 <= args.tile <= 128:
        parser.error("tile must be in [1, 128]")
    print("module {")
    print(BASELINE.read_text(encoding="utf-8"))
    print(blocked("tiled", args.tile, False))
    print(blocked("fused", args.tile, True))
    print("}")


if __name__ == "__main__":
    main()
