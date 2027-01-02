module {
  func.func @kernel(%x: i8) -> i8 {
    %v = arith.subi %x, %x : i8
    return %v : i8
  }
}
