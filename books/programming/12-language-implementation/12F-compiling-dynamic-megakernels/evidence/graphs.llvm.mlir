module {
  llvm.func @chain(%arg0: i32) -> i32 {
    %0 = llvm.mlir.constant(0 : i32) : i32
    %1 = llvm.mlir.constant(0 : i32) : i32
    %2 = llvm.mlir.constant(17 : i32) : i32
    %3 = llvm.add %arg0, %2 : i32
    %4 = llvm.add %3, %arg0 : i32
    %5 = llvm.mlir.constant(34 : i32) : i32
    %6 = llvm.add %arg0, %5 : i32
    %7 = llvm.add %6, %4 : i32
    %8 = llvm.mlir.constant(51 : i32) : i32
    %9 = llvm.add %arg0, %8 : i32
    %10 = llvm.add %9, %7 : i32
    %11 = llvm.mlir.constant(68 : i32) : i32
    %12 = llvm.add %arg0, %11 : i32
    %13 = llvm.add %12, %10 : i32
    %14 = llvm.add %arg0, %4 : i32
    %15 = llvm.add %14, %7 : i32
    %16 = llvm.add %15, %10 : i32
    %17 = llvm.add %16, %13 : i32
    llvm.return %17 : i32
  }
  llvm.func @diamond(%arg0: i32) -> i32 {
    %0 = llvm.mlir.constant(0 : i32) : i32
    %1 = llvm.mlir.constant(17 : i32) : i32
    %2 = llvm.add %arg0, %1 : i32
    %3 = llvm.mlir.constant(34 : i32) : i32
    %4 = llvm.add %arg0, %3 : i32
    %5 = llvm.add %4, %2 : i32
    %6 = llvm.mlir.constant(51 : i32) : i32
    %7 = llvm.add %arg0, %6 : i32
    %8 = llvm.add %7, %2 : i32
    %9 = llvm.mlir.constant(0 : i32) : i32
    %10 = llvm.add %arg0, %5 : i32
    %11 = llvm.add %10, %8 : i32
    %12 = llvm.mlir.constant(68 : i32) : i32
    %13 = llvm.add %arg0, %12 : i32
    %14 = llvm.add %13, %11 : i32
    %15 = llvm.add %14, %5 : i32
    %16 = llvm.add %11, %2 : i32
    %17 = llvm.add %16, %5 : i32
    %18 = llvm.add %17, %8 : i32
    %19 = llvm.add %18, %15 : i32
    llvm.return %19 : i32
  }
  llvm.func @mixed(%arg0: i32) -> i32 {
    %0 = llvm.mlir.constant(0 : i32) : i32
    %1 = llvm.mlir.constant(17 : i32) : i32
    %2 = llvm.add %arg0, %1 : i32
    %3 = llvm.mlir.constant(68 : i32) : i32
    %4 = llvm.add %arg0, %3 : i32
    %5 = llvm.mlir.constant(51 : i32) : i32
    %6 = llvm.add %arg0, %5 : i32
    %7 = llvm.add %6, %2 : i32
    %8 = llvm.mlir.constant(85 : i32) : i32
    %9 = llvm.add %arg0, %8 : i32
    %10 = llvm.add %9, %2 : i32
    %11 = llvm.add %10, %4 : i32
    %12 = llvm.mlir.constant(0 : i32) : i32
    %13 = llvm.add %arg0, %11 : i32
    %14 = llvm.mlir.constant(34 : i32) : i32
    %15 = llvm.add %arg0, %14 : i32
    %16 = llvm.add %15, %13 : i32
    %17 = llvm.add %16, %2 : i32
    %18 = llvm.mlir.constant(102 : i32) : i32
    %19 = llvm.add %arg0, %18 : i32
    %20 = llvm.add %19, %17 : i32
    %21 = llvm.add %20, %7 : i32
    %22 = llvm.add %21, %11 : i32
    %23 = llvm.mlir.constant(119 : i32) : i32
    %24 = llvm.add %arg0, %23 : i32
    %25 = llvm.add %24, %13 : i32
    %26 = llvm.add %25, %22 : i32
    %27 = llvm.mlir.constant(136 : i32) : i32
    %28 = llvm.add %arg0, %27 : i32
    %29 = llvm.add %28, %17 : i32
    %30 = llvm.add %29, %22 : i32
    %31 = llvm.add %30, %26 : i32
    %32 = llvm.add %13, %2 : i32
    %33 = llvm.add %32, %17 : i32
    %34 = llvm.add %33, %7 : i32
    %35 = llvm.add %34, %4 : i32
    %36 = llvm.add %35, %11 : i32
    %37 = llvm.add %36, %22 : i32
    %38 = llvm.add %37, %26 : i32
    %39 = llvm.add %38, %31 : i32
    llvm.return %39 : i32
  }
}

