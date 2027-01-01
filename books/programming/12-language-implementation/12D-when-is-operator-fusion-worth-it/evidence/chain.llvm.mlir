module {
  llvm.func @op0(%arg0: i32) -> i32 {
    %0 = llvm.mlir.constant(3 : i32) : i32
    %1 = llvm.mlir.constant(9 : i32) : i32
    %2 = llvm.add %arg0, %0 : i32
    %3 = llvm.xor %2, %1  : i32
    llvm.return %3 : i32
  }
  llvm.func @op1(%arg0: i32) -> i32 {
    %0 = llvm.mlir.constant(4 : i32) : i32
    %1 = llvm.mlir.constant(11 : i32) : i32
    %2 = llvm.add %arg0, %0 : i32
    %3 = llvm.xor %2, %1  : i32
    llvm.return %3 : i32
  }
  llvm.func @mlir_staged2(%arg0: i32) -> i32 {
    %0 = llvm.call @op0(%arg0) : (i32) -> i32
    %1 = llvm.call @op1(%0) : (i32) -> i32
    llvm.return %1 : i32
  }
  llvm.func @mlir_fused2(%arg0: i32) -> i32 {
    %0 = llvm.mlir.constant(3 : i32) : i32
    %1 = llvm.mlir.constant(9 : i32) : i32
    %2 = llvm.mlir.constant(4 : i32) : i32
    %3 = llvm.mlir.constant(11 : i32) : i32
    %4 = llvm.add %arg0, %0 : i32
    %5 = llvm.xor %4, %1  : i32
    %6 = llvm.add %5, %2 : i32
    %7 = llvm.xor %6, %3  : i32
    llvm.return %7 : i32
  }
}

