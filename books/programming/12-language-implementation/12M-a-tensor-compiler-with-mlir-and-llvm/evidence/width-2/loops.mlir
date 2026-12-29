module {
  func.func @baseline(%arg0: memref<?x?xi64>, %arg1: memref<?x?xi64>, %arg2: memref<?xi64>, %arg3: memref<?x?xi64>) attributes {llvm.emit_c_interface} {
    %c0 = arith.constant 0 : index
    %c1 = arith.constant 1 : index
    %c0_i64 = arith.constant 0 : i64
    %dim = memref.dim %arg0, %c0 : memref<?x?xi64>
    %dim_0 = memref.dim %arg1, %c1 : memref<?x?xi64>
    %alloc = memref.alloc(%dim, %dim_0) : memref<?x?xi64>
    scf.for %arg4 = %c0 to %dim step %c1 {
      scf.for %arg5 = %c0 to %dim_0 step %c1 {
        memref.store %c0_i64, %alloc[%arg4, %arg5] : memref<?x?xi64>
      }
    }
    %dim_1 = memref.dim %arg0, %c0 : memref<?x?xi64>
    %dim_2 = memref.dim %arg0, %c1 : memref<?x?xi64>
    %dim_3 = memref.dim %arg1, %c1 : memref<?x?xi64>
    scf.for %arg4 = %c0 to %dim_1 step %c1 {
      scf.for %arg5 = %c0 to %dim_3 step %c1 {
        scf.for %arg6 = %c0 to %dim_2 step %c1 {
          %0 = memref.load %arg0[%arg4, %arg6] : memref<?x?xi64>
          %1 = memref.load %arg1[%arg6, %arg5] : memref<?x?xi64>
          %2 = memref.load %alloc[%arg4, %arg5] : memref<?x?xi64>
          %3 = arith.muli %0, %1 : i64
          %4 = arith.addi %2, %3 : i64
          memref.store %4, %alloc[%arg4, %arg5] : memref<?x?xi64>
        }
      }
    }
    scf.for %arg4 = %c0 to %dim step %c1 {
      scf.for %arg5 = %c0 to %dim_0 step %c1 {
        %0 = memref.load %alloc[%arg4, %arg5] : memref<?x?xi64>
        %1 = memref.load %arg2[%arg5] : memref<?xi64>
        %2 = arith.addi %0, %1 : i64
        memref.store %2, %arg3[%arg4, %arg5] : memref<?x?xi64>
      }
    }
    memref.dealloc %alloc : memref<?x?xi64>
    return
  }
  func.func @tiled(%arg0: memref<?x?xi64>, %arg1: memref<?x?xi64>, %arg2: memref<?xi64>, %arg3: memref<?x?xi64>) attributes {llvm.emit_c_interface} {
    %c0 = arith.constant 0 : index
    %c1 = arith.constant 1 : index
    %c2 = arith.constant 2 : index
    %c0_i64 = arith.constant 0 : i64
    %dim = memref.dim %arg0, %c0 : memref<?x?xi64>
    %dim_0 = memref.dim %arg0, %c1 : memref<?x?xi64>
    %dim_1 = memref.dim %arg1, %c1 : memref<?x?xi64>
    %alloc = memref.alloc(%dim, %dim_1) : memref<?x?xi64>
    scf.for %arg4 = %c0 to %dim step %c2 {
      %0 = arith.addi %arg4, %c2 : index
      %1 = arith.minsi %0, %dim : index
      scf.for %arg5 = %c0 to %dim_1 step %c2 {
        %2 = arith.addi %arg5, %c2 : index
        %3 = arith.minsi %2, %dim_1 : index
        scf.for %arg6 = %arg4 to %1 step %c1 {
          scf.for %arg7 = %arg5 to %3 step %c1 {
            %4 = scf.for %arg8 = %c0 to %dim_0 step %c2 iter_args(%arg9 = %c0_i64) -> (i64) {
              %5 = arith.addi %arg8, %c2 : index
              %6 = arith.minsi %5, %dim_0 : index
              %7 = scf.for %arg10 = %arg8 to %6 step %c1 iter_args(%arg11 = %arg9) -> (i64) {
                %8 = memref.load %arg0[%arg6, %arg10] : memref<?x?xi64>
                %9 = memref.load %arg1[%arg10, %arg7] : memref<?x?xi64>
                %10 = arith.muli %8, %9 : i64
                %11 = arith.addi %arg11, %10 : i64
                scf.yield %11 : i64
              }
              scf.yield %7 : i64
            }
            memref.store %4, %alloc[%arg6, %arg7] : memref<?x?xi64>
          }
        }
      }
    }
    scf.for %arg4 = %c0 to %dim step %c1 {
      scf.for %arg5 = %c0 to %dim_1 step %c1 {
        %0 = memref.load %alloc[%arg4, %arg5] : memref<?x?xi64>
        %1 = memref.load %arg2[%arg5] : memref<?xi64>
        %2 = arith.addi %0, %1 : i64
        memref.store %2, %arg3[%arg4, %arg5] : memref<?x?xi64>
      }
    }
    memref.dealloc %alloc : memref<?x?xi64>
    return
  }
  func.func @fused(%arg0: memref<?x?xi64>, %arg1: memref<?x?xi64>, %arg2: memref<?xi64>, %arg3: memref<?x?xi64>) attributes {llvm.emit_c_interface} {
    %c0 = arith.constant 0 : index
    %c1 = arith.constant 1 : index
    %c2 = arith.constant 2 : index
    %c0_i64 = arith.constant 0 : i64
    %dim = memref.dim %arg0, %c0 : memref<?x?xi64>
    %dim_0 = memref.dim %arg0, %c1 : memref<?x?xi64>
    %dim_1 = memref.dim %arg1, %c1 : memref<?x?xi64>
    scf.for %arg4 = %c0 to %dim step %c2 {
      %0 = arith.addi %arg4, %c2 : index
      %1 = arith.minsi %0, %dim : index
      scf.for %arg5 = %c0 to %dim_1 step %c2 {
        %2 = arith.addi %arg5, %c2 : index
        %3 = arith.minsi %2, %dim_1 : index
        scf.for %arg6 = %arg4 to %1 step %c1 {
          scf.for %arg7 = %arg5 to %3 step %c1 {
            %4 = scf.for %arg8 = %c0 to %dim_0 step %c2 iter_args(%arg9 = %c0_i64) -> (i64) {
              %7 = arith.addi %arg8, %c2 : index
              %8 = arith.minsi %7, %dim_0 : index
              %9 = scf.for %arg10 = %arg8 to %8 step %c1 iter_args(%arg11 = %arg9) -> (i64) {
                %10 = memref.load %arg0[%arg6, %arg10] : memref<?x?xi64>
                %11 = memref.load %arg1[%arg10, %arg7] : memref<?x?xi64>
                %12 = arith.muli %10, %11 : i64
                %13 = arith.addi %arg11, %12 : i64
                scf.yield %13 : i64
              }
              scf.yield %9 : i64
            }
            %5 = memref.load %arg2[%arg7] : memref<?xi64>
            %6 = arith.addi %4, %5 : i64
            memref.store %6, %arg3[%arg6, %arg7] : memref<?x?xi64>
          }
        }
      }
    }
    return
  }
}

