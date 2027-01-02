module {
  func.func @kernel(%arg0: i8) -> i8 {
    %c3_i8 = arith.constant 3 : i8
    %0 = arith.muli %arg0, %c3_i8 : i8
    return %0 : i8
  }
}

