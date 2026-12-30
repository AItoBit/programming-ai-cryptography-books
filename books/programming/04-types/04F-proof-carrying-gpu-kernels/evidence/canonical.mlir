module {
  gpu.module @tiles {
    gpu.func @copy(%arg0: memref<?x?xf32>, %arg1: memref<?x?xf32>) kernel {
      %c0 = arith.constant 0 : index
      %c1 = arith.constant 1 : index
      %c8 = arith.constant 8 : index
      %c16 = arith.constant 16 : index
      %block_id_y = gpu.block_id  y
      %block_id_x = gpu.block_id  x
      %thread_id_y = gpu.thread_id  y
      %thread_id_x = gpu.thread_id  x
      %0 = arith.muli %block_id_y, %c8 : index
      %1 = arith.muli %block_id_x, %c16 : index
      %2 = arith.addi %0, %thread_id_y : index
      %3 = arith.addi %1, %thread_id_x : index
      %dim = memref.dim %arg0, %c0 : memref<?x?xf32>
      %dim_0 = memref.dim %arg0, %c1 : memref<?x?xf32>
      %4 = arith.cmpi ult, %2, %dim : index
      %5 = arith.cmpi ult, %3, %dim_0 : index
      %6 = arith.andi %4, %5 : i1
      scf.if %6 {
        %7 = memref.load %arg0[%2, %3] : memref<?x?xf32>
        memref.store %7, %arg1[%2, %3] : memref<?x?xf32>
      }
      gpu.return
    }
  }
}

