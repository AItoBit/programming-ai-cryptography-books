module {
  func.func @kernel(%arg0: i8) -> i8 {
    %0 = arith.xori %arg0, %arg0 : i8
    return %0 : i8
  }
}

