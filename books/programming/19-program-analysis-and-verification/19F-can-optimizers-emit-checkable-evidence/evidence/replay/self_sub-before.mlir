module {
  func.func @kernel(%arg0: i8) -> i8 {
    %0 = arith.subi %arg0, %arg0 : i8
    return %0 : i8
  }
}

