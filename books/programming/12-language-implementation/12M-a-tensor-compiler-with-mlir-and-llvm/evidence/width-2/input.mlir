module {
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

func.func @tiled(%a: memref<?x?xi64>, %b: memref<?x?xi64>,
                    %bias: memref<?xi64>, %out: memref<?x?xi64>) attributes {llvm.emit_c_interface} {
  %c0 = arith.constant 0 : index
  %c1 = arith.constant 1 : index
  %t = arith.constant 2 : index
  %zero = arith.constant 0 : i64
  %m = memref.dim %a, %c0 : memref<?x?xi64>
  %k = memref.dim %a, %c1 : memref<?x?xi64>
  %n = memref.dim %b, %c1 : memref<?x?xi64>
  %tmp = memref.alloc(%m, %n) : memref<?x?xi64>
  scf.for %ii = %c0 to %m step %t {
    %imax = arith.addi %ii, %t : index
    %ie = arith.minsi %imax, %m : index
    scf.for %jj = %c0 to %n step %t {
      %jmax = arith.addi %jj, %t : index
      %je = arith.minsi %jmax, %n : index
      scf.for %i = %ii to %ie step %c1 {
        scf.for %j = %jj to %je step %c1 {
          %product = scf.for %kk = %c0 to %k step %t
              iter_args(%carry = %zero) -> (i64) {
            %kmax = arith.addi %kk, %t : index
            %ke = arith.minsi %kmax, %k : index
            %partial = scf.for %p = %kk to %ke step %c1
                iter_args(%sum = %carry) -> (i64) {
              %x = memref.load %a[%i, %p] : memref<?x?xi64>
              %y = memref.load %b[%p, %j] : memref<?x?xi64>
              %xy = arith.muli %x, %y : i64
              %next = arith.addi %sum, %xy : i64
              scf.yield %next : i64
            }
            scf.yield %partial : i64
          }
          memref.store %product, %tmp[%i, %j] : memref<?x?xi64>
        }
      }
    }
  }
  scf.for %r = %c0 to %m step %c1 {
    scf.for %c = %c0 to %n step %c1 {
      %p = memref.load %tmp[%r, %c] : memref<?x?xi64>
      %d = memref.load %bias[%c] : memref<?xi64>
      %v = arith.addi %p, %d : i64
      memref.store %v, %out[%r, %c] : memref<?x?xi64>
    }
  }
  memref.dealloc %tmp : memref<?x?xi64>
  return
}

func.func @fused(%a: memref<?x?xi64>, %b: memref<?x?xi64>,
                    %bias: memref<?xi64>, %out: memref<?x?xi64>) attributes {llvm.emit_c_interface} {
  %c0 = arith.constant 0 : index
  %c1 = arith.constant 1 : index
  %t = arith.constant 2 : index
  %zero = arith.constant 0 : i64
  %m = memref.dim %a, %c0 : memref<?x?xi64>
  %k = memref.dim %a, %c1 : memref<?x?xi64>
  %n = memref.dim %b, %c1 : memref<?x?xi64>
  scf.for %ii = %c0 to %m step %t {
    %imax = arith.addi %ii, %t : index
    %ie = arith.minsi %imax, %m : index
    scf.for %jj = %c0 to %n step %t {
      %jmax = arith.addi %jj, %t : index
      %je = arith.minsi %jmax, %n : index
      scf.for %i = %ii to %ie step %c1 {
        scf.for %j = %jj to %je step %c1 {
          %product = scf.for %kk = %c0 to %k step %t
              iter_args(%carry = %zero) -> (i64) {
            %kmax = arith.addi %kk, %t : index
            %ke = arith.minsi %kmax, %k : index
            %partial = scf.for %p = %kk to %ke step %c1
                iter_args(%sum = %carry) -> (i64) {
              %x = memref.load %a[%i, %p] : memref<?x?xi64>
              %y = memref.load %b[%p, %j] : memref<?x?xi64>
              %xy = arith.muli %x, %y : i64
              %next = arith.addi %sum, %xy : i64
              scf.yield %next : i64
            }
            scf.yield %partial : i64
          }
          %d = memref.load %bias[%j] : memref<?xi64>
        %v = arith.addi %product, %d : i64
        memref.store %v, %out[%i, %j] : memref<?x?xi64>
        }
      }
    }
  }
  return
}

}
