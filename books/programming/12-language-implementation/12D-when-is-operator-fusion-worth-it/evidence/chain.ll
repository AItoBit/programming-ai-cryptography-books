; ModuleID = 'LLVMDialectModule'
source_filename = "LLVMDialectModule"

define i32 @op0(i32 %0) {
  %2 = add i32 %0, 3
  %3 = xor i32 %2, 9
  ret i32 %3
}

define i32 @op1(i32 %0) {
  %2 = add i32 %0, 4
  %3 = xor i32 %2, 11
  ret i32 %3
}

define i32 @mlir_staged2(i32 %0) {
  %2 = call i32 @op0(i32 %0)
  %3 = call i32 @op1(i32 %2)
  ret i32 %3
}

define i32 @mlir_fused2(i32 %0) {
  %2 = add i32 %0, 3
  %3 = xor i32 %2, 9
  %4 = add i32 %3, 4
  %5 = xor i32 %4, 11
  ret i32 %5
}

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}
