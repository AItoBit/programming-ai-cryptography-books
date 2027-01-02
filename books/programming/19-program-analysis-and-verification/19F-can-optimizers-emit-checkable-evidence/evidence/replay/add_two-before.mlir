module {
  func.func @kernel(%arg0: i8) -> i8 {
    %c2_i8 = arith.constant 2 : i8
    %0 = arith.addi %arg0, %c2_i8 : i8
    return %0 : i8
  }
}

