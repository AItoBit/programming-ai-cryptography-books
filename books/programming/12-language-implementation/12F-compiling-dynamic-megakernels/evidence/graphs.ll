; ModuleID = 'LLVMDialectModule'
source_filename = "LLVMDialectModule"

define i32 @chain(i32 %0) {
  %2 = add i32 %0, 17
  %3 = add i32 %2, %0
  %4 = add i32 %0, 34
  %5 = add i32 %4, %3
  %6 = add i32 %0, 51
  %7 = add i32 %6, %5
  %8 = add i32 %0, 68
  %9 = add i32 %8, %7
  %10 = add i32 %0, %3
  %11 = add i32 %10, %5
  %12 = add i32 %11, %7
  %13 = add i32 %12, %9
  ret i32 %13
}

define i32 @diamond(i32 %0) {
  %2 = add i32 %0, 17
  %3 = add i32 %0, 34
  %4 = add i32 %3, %2
  %5 = add i32 %0, 51
  %6 = add i32 %5, %2
  %7 = add i32 %0, %4
  %8 = add i32 %7, %6
  %9 = add i32 %0, 68
  %10 = add i32 %9, %8
  %11 = add i32 %10, %4
  %12 = add i32 %8, %2
  %13 = add i32 %12, %4
  %14 = add i32 %13, %6
  %15 = add i32 %14, %11
  ret i32 %15
}

define i32 @mixed(i32 %0) {
  %2 = add i32 %0, 17
  %3 = add i32 %0, 68
  %4 = add i32 %0, 51
  %5 = add i32 %4, %2
  %6 = add i32 %0, 85
  %7 = add i32 %6, %2
  %8 = add i32 %7, %3
  %9 = add i32 %0, %8
  %10 = add i32 %0, 34
  %11 = add i32 %10, %9
  %12 = add i32 %11, %2
  %13 = add i32 %0, 102
  %14 = add i32 %13, %12
  %15 = add i32 %14, %5
  %16 = add i32 %15, %8
  %17 = add i32 %0, 119
  %18 = add i32 %17, %9
  %19 = add i32 %18, %16
  %20 = add i32 %0, 136
  %21 = add i32 %20, %12
  %22 = add i32 %21, %16
  %23 = add i32 %22, %19
  %24 = add i32 %9, %2
  %25 = add i32 %24, %12
  %26 = add i32 %25, %5
  %27 = add i32 %26, %3
  %28 = add i32 %27, %8
  %29 = add i32 %28, %16
  %30 = add i32 %29, %19
  %31 = add i32 %30, %23
  ret i32 %31
}

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}
