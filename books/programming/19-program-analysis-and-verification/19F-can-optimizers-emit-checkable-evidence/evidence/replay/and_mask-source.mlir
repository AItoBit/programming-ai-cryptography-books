module {
  func.func @kernel(%x: i8) -> i8 {
    %lit = arith.constant -1 : i8
    %v = arith.andi %x, %lit : i8
    return %v : i8
  }
}
