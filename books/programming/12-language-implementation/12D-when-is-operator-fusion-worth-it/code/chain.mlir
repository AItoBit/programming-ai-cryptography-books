module {
  func.func @op0(%x: i32) -> i32 {
    %c3 = arith.constant 3 : i32
    %c9 = arith.constant 9 : i32
    %a = arith.addi %x, %c3 : i32
    %out = arith.xori %a, %c9 : i32
    return %out : i32
  }
  func.func @op1(%x: i32) -> i32 {
    %c4 = arith.constant 4 : i32
    %c11 = arith.constant 11 : i32
    %a = arith.addi %x, %c4 : i32
    %out = arith.xori %a, %c11 : i32
    return %out : i32
  }
  func.func @mlir_staged2(%x: i32) -> i32 {
    %a = func.call @op0(%x) : (i32) -> i32
    %out = func.call @op1(%a) : (i32) -> i32
    return %out : i32
  }
  func.func @mlir_fused2(%x: i32) -> i32 {
    %c3 = arith.constant 3 : i32
    %c9 = arith.constant 9 : i32
    %c4 = arith.constant 4 : i32
    %c11 = arith.constant 11 : i32
    %a = arith.addi %x, %c3 : i32
    %t = arith.xori %a, %c9 : i32
    %b = arith.addi %t, %c4 : i32
    %out = arith.xori %b, %c11 : i32
    return %out : i32
  }
}
