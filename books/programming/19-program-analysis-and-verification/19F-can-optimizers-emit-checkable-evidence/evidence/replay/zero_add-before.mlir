module {
  func.func @kernel(%arg0: i8) -> i8 {
    %c0_i8 = arith.constant 0 : i8
    %0 = arith.addi %c0_i8, %arg0 : i8
    return %0 : i8
  }
}

