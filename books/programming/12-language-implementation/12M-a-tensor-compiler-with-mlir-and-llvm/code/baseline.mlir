func.func @baseline(%a: memref<?x?xi64>, %b: memref<?x?xi64>,
                    %bias: memref<?xi64>, %out: memref<?x?xi64>) attributes {llvm.emit_c_interface} {
  %c0 = arith.constant 0 : index
  %c1 = arith.constant 1 : index
  %zero = arith.constant 0 : i64
  %m = memref.dim %a, %c0 : memref<?x?xi64>
  %n = memref.dim %b, %c1 : memref<?x?xi64>
  %tmp = memref.alloc(%m, %n) : memref<?x?xi64>
  linalg.fill ins(%zero : i64) outs(%tmp : memref<?x?xi64>)
  linalg.matmul ins(%a, %b : memref<?x?xi64>, memref<?x?xi64>) outs(%tmp : memref<?x?xi64>)
  linalg.generic {
    indexing_maps = [affine_map<(i,j) -> (i,j)>, affine_map<(i,j) -> (j)>,
                     affine_map<(i,j) -> (i,j)>],
    iterator_types = ["parallel", "parallel"]
  } ins(%tmp, %bias : memref<?x?xi64>, memref<?xi64>) outs(%out : memref<?x?xi64>) {
  ^bb0(%p: i64, %d: i64, %old: i64):
    %sum = arith.addi %p, %d : i64
    linalg.yield %sum : i64
  }
  memref.dealloc %tmp : memref<?x?xi64>
  return
}
