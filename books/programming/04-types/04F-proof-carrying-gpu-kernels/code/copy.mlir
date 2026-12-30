// Contract: launch (gx,gy,1) blocks of (16,8,1) threads. The source and
// destination are disjoint, dense identity-layout memrefs of equal shape.
module {
  gpu.module @tiles {
    gpu.func @copy(%src: memref<?x?xf32>, %dst: memref<?x?xf32>) kernel {
      %z = arith.constant 0 : index
      %o = arith.constant 1 : index
      %ty = arith.constant 8 : index
      %tx = arith.constant 16 : index
      %by = gpu.block_id y
      %bx = gpu.block_id x
      %y = gpu.thread_id y
      %x = gpu.thread_id x
      %r0 = arith.muli %by, %ty : index
      %c0 = arith.muli %bx, %tx : index
      %r = arith.addi %r0, %y : index
      %c = arith.addi %c0, %x : index
      %h = memref.dim %src, %z : memref<?x?xf32>
      %w = memref.dim %src, %o : memref<?x?xf32>
      %row_ok = arith.cmpi ult, %r, %h : index
      %col_ok = arith.cmpi ult, %c, %w : index
      %live = arith.andi %row_ok, %col_ok : i1
      scf.if %live {
        %v = memref.load %src[%r, %c] : memref<?x?xf32>
        memref.store %v, %dst[%r, %c] : memref<?x?xf32>
      }
      gpu.return
    }
  }
}
