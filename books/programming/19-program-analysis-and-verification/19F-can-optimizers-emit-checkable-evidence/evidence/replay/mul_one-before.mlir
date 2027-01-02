module {
  func.func @kernel(%arg0: i8) -> i8 {
    %c1_i8 = arith.constant 1 : i8
    %0 = arith.muli %arg0, %c1_i8 : i8
    return %0 : i8
  }
}

