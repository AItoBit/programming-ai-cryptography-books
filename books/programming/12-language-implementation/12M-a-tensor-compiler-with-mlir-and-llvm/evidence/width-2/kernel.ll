; ModuleID = 'LLVMDialectModule'
source_filename = "LLVMDialectModule"

declare void @free(ptr)

declare ptr @malloc(i64)

define void @baseline(ptr %0, ptr %1, i64 %2, i64 %3, i64 %4, i64 %5, i64 %6, ptr %7, ptr %8, i64 %9, i64 %10, i64 %11, i64 %12, i64 %13, ptr %14, ptr %15, i64 %16, i64 %17, i64 %18, ptr %19, ptr %20, i64 %21, i64 %22, i64 %23, i64 %24, i64 %25) {
  %27 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %19, 0
  %28 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, ptr %20, 1
  %29 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %28, i64 %21, 2
  %30 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %29, i64 %22, 3, 0
  %31 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %30, i64 %24, 4, 0
  %32 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %31, i64 %23, 3, 1
  %33 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %32, i64 %25, 4, 1
  %34 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } undef, ptr %14, 0
  %35 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %34, ptr %15, 1
  %36 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %35, i64 %16, 2
  %37 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %36, i64 %17, 3, 0
  %38 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %37, i64 %18, 4, 0
  %39 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %7, 0
  %40 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %39, ptr %8, 1
  %41 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %40, i64 %9, 2
  %42 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %41, i64 %10, 3, 0
  %43 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %42, i64 %12, 4, 0
  %44 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %43, i64 %11, 3, 1
  %45 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %44, i64 %13, 4, 1
  %46 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %0, 0
  %47 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %46, ptr %1, 1
  %48 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %47, i64 %2, 2
  %49 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %48, i64 %3, 3, 0
  %50 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %49, i64 %5, 4, 0
  %51 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %50, i64 %4, 3, 1
  %52 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %51, i64 %6, 4, 1
  %53 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 3, 0
  %54 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 3, 1
  %55 = mul i64 %54, %53
  %56 = getelementptr i64, ptr null, i64 %55
  %57 = ptrtoint ptr %56 to i64
  %58 = call ptr @malloc(i64 %57)
  %59 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %58, 0
  %60 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %59, ptr %58, 1
  %61 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %60, i64 0, 2
  %62 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %61, i64 %53, 3, 0
  %63 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %62, i64 %54, 3, 1
  %64 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %63, i64 %54, 4, 0
  %65 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %64, i64 1, 4, 1
  br label %66

66:                                               ; preds = %80, %26
  %67 = phi i64 [ %81, %80 ], [ 0, %26 ]
  %68 = icmp slt i64 %67, %53
  br i1 %68, label %69, label %82

69:                                               ; preds = %66
  br label %70

70:                                               ; preds = %73, %69
  %71 = phi i64 [ %79, %73 ], [ 0, %69 ]
  %72 = icmp slt i64 %71, %54
  br i1 %72, label %73, label %80

73:                                               ; preds = %70
  %74 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, 1
  %75 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, 4, 0
  %76 = mul i64 %67, %75
  %77 = add i64 %76, %71
  %78 = getelementptr i64, ptr %74, i64 %77
  store i64 0, ptr %78, align 4
  %79 = add i64 %71, 1
  br label %70

80:                                               ; preds = %70
  %81 = add i64 %67, 1
  br label %66

82:                                               ; preds = %66
  %83 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 3, 0
  %84 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 3, 1
  %85 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 3, 1
  br label %86

86:                                               ; preds = %126, %82
  %87 = phi i64 [ %127, %126 ], [ 0, %82 ]
  %88 = icmp slt i64 %87, %83
  br i1 %88, label %89, label %128

89:                                               ; preds = %86
  br label %90

90:                                               ; preds = %124, %89
  %91 = phi i64 [ %125, %124 ], [ 0, %89 ]
  %92 = icmp slt i64 %91, %85
  br i1 %92, label %93, label %126

93:                                               ; preds = %90
  br label %94

94:                                               ; preds = %97, %93
  %95 = phi i64 [ %123, %97 ], [ 0, %93 ]
  %96 = icmp slt i64 %95, %84
  br i1 %96, label %97, label %124

97:                                               ; preds = %94
  %98 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 1
  %99 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 4, 0
  %100 = mul i64 %87, %99
  %101 = add i64 %100, %95
  %102 = getelementptr i64, ptr %98, i64 %101
  %103 = load i64, ptr %102, align 4
  %104 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 1
  %105 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 4, 0
  %106 = mul i64 %95, %105
  %107 = add i64 %106, %91
  %108 = getelementptr i64, ptr %104, i64 %107
  %109 = load i64, ptr %108, align 4
  %110 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, 1
  %111 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, 4, 0
  %112 = mul i64 %87, %111
  %113 = add i64 %112, %91
  %114 = getelementptr i64, ptr %110, i64 %113
  %115 = load i64, ptr %114, align 4
  %116 = mul i64 %103, %109
  %117 = add i64 %115, %116
  %118 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, 1
  %119 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, 4, 0
  %120 = mul i64 %87, %119
  %121 = add i64 %120, %91
  %122 = getelementptr i64, ptr %118, i64 %121
  store i64 %117, ptr %122, align 4
  %123 = add i64 %95, 1
  br label %94

124:                                              ; preds = %94
  %125 = add i64 %91, 1
  br label %90

126:                                              ; preds = %90
  %127 = add i64 %87, 1
  br label %86

128:                                              ; preds = %86
  br label %129

129:                                              ; preds = %153, %128
  %130 = phi i64 [ %154, %153 ], [ 0, %128 ]
  %131 = icmp slt i64 %130, %53
  br i1 %131, label %132, label %155

132:                                              ; preds = %129
  br label %133

133:                                              ; preds = %136, %132
  %134 = phi i64 [ %152, %136 ], [ 0, %132 ]
  %135 = icmp slt i64 %134, %54
  br i1 %135, label %136, label %153

136:                                              ; preds = %133
  %137 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, 1
  %138 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, 4, 0
  %139 = mul i64 %130, %138
  %140 = add i64 %139, %134
  %141 = getelementptr i64, ptr %137, i64 %140
  %142 = load i64, ptr %141, align 4
  %143 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %38, 1
  %144 = getelementptr i64, ptr %143, i64 %134
  %145 = load i64, ptr %144, align 4
  %146 = add i64 %142, %145
  %147 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %33, 1
  %148 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %33, 4, 0
  %149 = mul i64 %130, %148
  %150 = add i64 %149, %134
  %151 = getelementptr i64, ptr %147, i64 %150
  store i64 %146, ptr %151, align 4
  %152 = add i64 %134, 1
  br label %133

153:                                              ; preds = %133
  %154 = add i64 %130, 1
  br label %129

155:                                              ; preds = %129
  %156 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, 0
  call void @free(ptr %156)
  ret void
}

define void @_mlir_ciface_baseline(ptr %0, ptr %1, ptr %2, ptr %3) {
  %5 = load { ptr, ptr, i64, [2 x i64], [2 x i64] }, ptr %0, align 8
  %6 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 0
  %7 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 1
  %8 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 2
  %9 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 3, 0
  %10 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 3, 1
  %11 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 4, 0
  %12 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 4, 1
  %13 = load { ptr, ptr, i64, [2 x i64], [2 x i64] }, ptr %1, align 8
  %14 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 0
  %15 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 1
  %16 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 2
  %17 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 3, 0
  %18 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 3, 1
  %19 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 4, 0
  %20 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 4, 1
  %21 = load { ptr, ptr, i64, [1 x i64], [1 x i64] }, ptr %2, align 8
  %22 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 0
  %23 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 1
  %24 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 2
  %25 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 3, 0
  %26 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 4, 0
  %27 = load { ptr, ptr, i64, [2 x i64], [2 x i64] }, ptr %3, align 8
  %28 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 0
  %29 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 1
  %30 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 2
  %31 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 3, 0
  %32 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 3, 1
  %33 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 4, 0
  %34 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 4, 1
  call void @baseline(ptr %6, ptr %7, i64 %8, i64 %9, i64 %10, i64 %11, i64 %12, ptr %14, ptr %15, i64 %16, i64 %17, i64 %18, i64 %19, i64 %20, ptr %22, ptr %23, i64 %24, i64 %25, i64 %26, ptr %28, ptr %29, i64 %30, i64 %31, i64 %32, i64 %33, i64 %34)
  ret void
}

define void @tiled(ptr %0, ptr %1, i64 %2, i64 %3, i64 %4, i64 %5, i64 %6, ptr %7, ptr %8, i64 %9, i64 %10, i64 %11, i64 %12, i64 %13, ptr %14, ptr %15, i64 %16, i64 %17, i64 %18, ptr %19, ptr %20, i64 %21, i64 %22, i64 %23, i64 %24, i64 %25) {
  %27 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %19, 0
  %28 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, ptr %20, 1
  %29 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %28, i64 %21, 2
  %30 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %29, i64 %22, 3, 0
  %31 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %30, i64 %24, 4, 0
  %32 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %31, i64 %23, 3, 1
  %33 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %32, i64 %25, 4, 1
  %34 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } undef, ptr %14, 0
  %35 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %34, ptr %15, 1
  %36 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %35, i64 %16, 2
  %37 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %36, i64 %17, 3, 0
  %38 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %37, i64 %18, 4, 0
  %39 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %7, 0
  %40 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %39, ptr %8, 1
  %41 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %40, i64 %9, 2
  %42 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %41, i64 %10, 3, 0
  %43 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %42, i64 %12, 4, 0
  %44 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %43, i64 %11, 3, 1
  %45 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %44, i64 %13, 4, 1
  %46 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %0, 0
  %47 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %46, ptr %1, 1
  %48 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %47, i64 %2, 2
  %49 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %48, i64 %3, 3, 0
  %50 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %49, i64 %5, 4, 0
  %51 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %50, i64 %4, 3, 1
  %52 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %51, i64 %6, 4, 1
  %53 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 3, 0
  %54 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 3, 1
  %55 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 3, 1
  %56 = mul i64 %55, %53
  %57 = getelementptr i64, ptr null, i64 %56
  %58 = ptrtoint ptr %57 to i64
  %59 = call ptr @malloc(i64 %58)
  %60 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %59, 0
  %61 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %60, ptr %59, 1
  %62 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %61, i64 0, 2
  %63 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %62, i64 %53, 3, 0
  %64 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %63, i64 %55, 3, 1
  %65 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %64, i64 %55, 4, 0
  %66 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %65, i64 1, 4, 1
  br label %67

67:                                               ; preds = %127, %26
  %68 = phi i64 [ %128, %127 ], [ 0, %26 ]
  %69 = icmp slt i64 %68, %53
  br i1 %69, label %70, label %129

70:                                               ; preds = %67
  %71 = add i64 %68, 2
  %72 = call i64 @llvm.smin.i64(i64 %71, i64 %53)
  br label %73

73:                                               ; preds = %125, %70
  %74 = phi i64 [ %126, %125 ], [ 0, %70 ]
  %75 = icmp slt i64 %74, %55
  br i1 %75, label %76, label %127

76:                                               ; preds = %73
  %77 = add i64 %74, 2
  %78 = call i64 @llvm.smin.i64(i64 %77, i64 %55)
  br label %79

79:                                               ; preds = %123, %76
  %80 = phi i64 [ %124, %123 ], [ %68, %76 ]
  %81 = icmp slt i64 %80, %72
  br i1 %81, label %82, label %125

82:                                               ; preds = %79
  br label %83

83:                                               ; preds = %116, %82
  %84 = phi i64 [ %122, %116 ], [ %74, %82 ]
  %85 = icmp slt i64 %84, %78
  br i1 %85, label %86, label %123

86:                                               ; preds = %83
  br label %87

87:                                               ; preds = %114, %86
  %88 = phi i64 [ %115, %114 ], [ 0, %86 ]
  %89 = phi i64 [ %96, %114 ], [ 0, %86 ]
  %90 = icmp slt i64 %88, %54
  br i1 %90, label %91, label %116

91:                                               ; preds = %87
  %92 = add i64 %88, 2
  %93 = call i64 @llvm.smin.i64(i64 %92, i64 %54)
  br label %94

94:                                               ; preds = %98, %91
  %95 = phi i64 [ %113, %98 ], [ %88, %91 ]
  %96 = phi i64 [ %112, %98 ], [ %89, %91 ]
  %97 = icmp slt i64 %95, %93
  br i1 %97, label %98, label %114

98:                                               ; preds = %94
  %99 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 1
  %100 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 4, 0
  %101 = mul i64 %80, %100
  %102 = add i64 %101, %95
  %103 = getelementptr i64, ptr %99, i64 %102
  %104 = load i64, ptr %103, align 4
  %105 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 1
  %106 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 4, 0
  %107 = mul i64 %95, %106
  %108 = add i64 %107, %84
  %109 = getelementptr i64, ptr %105, i64 %108
  %110 = load i64, ptr %109, align 4
  %111 = mul i64 %104, %110
  %112 = add i64 %96, %111
  %113 = add i64 %95, 1
  br label %94

114:                                              ; preds = %94
  %115 = add i64 %88, 2
  br label %87

116:                                              ; preds = %87
  %117 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %66, 1
  %118 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %66, 4, 0
  %119 = mul i64 %80, %118
  %120 = add i64 %119, %84
  %121 = getelementptr i64, ptr %117, i64 %120
  store i64 %89, ptr %121, align 4
  %122 = add i64 %84, 1
  br label %83

123:                                              ; preds = %83
  %124 = add i64 %80, 1
  br label %79

125:                                              ; preds = %79
  %126 = add i64 %74, 2
  br label %73

127:                                              ; preds = %73
  %128 = add i64 %68, 2
  br label %67

129:                                              ; preds = %67
  br label %130

130:                                              ; preds = %154, %129
  %131 = phi i64 [ %155, %154 ], [ 0, %129 ]
  %132 = icmp slt i64 %131, %53
  br i1 %132, label %133, label %156

133:                                              ; preds = %130
  br label %134

134:                                              ; preds = %137, %133
  %135 = phi i64 [ %153, %137 ], [ 0, %133 ]
  %136 = icmp slt i64 %135, %55
  br i1 %136, label %137, label %154

137:                                              ; preds = %134
  %138 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %66, 1
  %139 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %66, 4, 0
  %140 = mul i64 %131, %139
  %141 = add i64 %140, %135
  %142 = getelementptr i64, ptr %138, i64 %141
  %143 = load i64, ptr %142, align 4
  %144 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %38, 1
  %145 = getelementptr i64, ptr %144, i64 %135
  %146 = load i64, ptr %145, align 4
  %147 = add i64 %143, %146
  %148 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %33, 1
  %149 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %33, 4, 0
  %150 = mul i64 %131, %149
  %151 = add i64 %150, %135
  %152 = getelementptr i64, ptr %148, i64 %151
  store i64 %147, ptr %152, align 4
  %153 = add i64 %135, 1
  br label %134

154:                                              ; preds = %134
  %155 = add i64 %131, 1
  br label %130

156:                                              ; preds = %130
  %157 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %66, 0
  call void @free(ptr %157)
  ret void
}

define void @_mlir_ciface_tiled(ptr %0, ptr %1, ptr %2, ptr %3) {
  %5 = load { ptr, ptr, i64, [2 x i64], [2 x i64] }, ptr %0, align 8
  %6 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 0
  %7 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 1
  %8 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 2
  %9 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 3, 0
  %10 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 3, 1
  %11 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 4, 0
  %12 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 4, 1
  %13 = load { ptr, ptr, i64, [2 x i64], [2 x i64] }, ptr %1, align 8
  %14 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 0
  %15 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 1
  %16 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 2
  %17 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 3, 0
  %18 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 3, 1
  %19 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 4, 0
  %20 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 4, 1
  %21 = load { ptr, ptr, i64, [1 x i64], [1 x i64] }, ptr %2, align 8
  %22 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 0
  %23 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 1
  %24 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 2
  %25 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 3, 0
  %26 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 4, 0
  %27 = load { ptr, ptr, i64, [2 x i64], [2 x i64] }, ptr %3, align 8
  %28 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 0
  %29 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 1
  %30 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 2
  %31 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 3, 0
  %32 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 3, 1
  %33 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 4, 0
  %34 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 4, 1
  call void @tiled(ptr %6, ptr %7, i64 %8, i64 %9, i64 %10, i64 %11, i64 %12, ptr %14, ptr %15, i64 %16, i64 %17, i64 %18, i64 %19, i64 %20, ptr %22, ptr %23, i64 %24, i64 %25, i64 %26, ptr %28, ptr %29, i64 %30, i64 %31, i64 %32, i64 %33, i64 %34)
  ret void
}

define void @fused(ptr %0, ptr %1, i64 %2, i64 %3, i64 %4, i64 %5, i64 %6, ptr %7, ptr %8, i64 %9, i64 %10, i64 %11, i64 %12, i64 %13, ptr %14, ptr %15, i64 %16, i64 %17, i64 %18, ptr %19, ptr %20, i64 %21, i64 %22, i64 %23, i64 %24, i64 %25) {
  %27 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %19, 0
  %28 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, ptr %20, 1
  %29 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %28, i64 %21, 2
  %30 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %29, i64 %22, 3, 0
  %31 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %30, i64 %24, 4, 0
  %32 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %31, i64 %23, 3, 1
  %33 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %32, i64 %25, 4, 1
  %34 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } undef, ptr %14, 0
  %35 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %34, ptr %15, 1
  %36 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %35, i64 %16, 2
  %37 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %36, i64 %17, 3, 0
  %38 = insertvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %37, i64 %18, 4, 0
  %39 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %7, 0
  %40 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %39, ptr %8, 1
  %41 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %40, i64 %9, 2
  %42 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %41, i64 %10, 3, 0
  %43 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %42, i64 %12, 4, 0
  %44 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %43, i64 %11, 3, 1
  %45 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %44, i64 %13, 4, 1
  %46 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } undef, ptr %0, 0
  %47 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %46, ptr %1, 1
  %48 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %47, i64 %2, 2
  %49 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %48, i64 %3, 3, 0
  %50 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %49, i64 %5, 4, 0
  %51 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %50, i64 %4, 3, 1
  %52 = insertvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %51, i64 %6, 4, 1
  %53 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 3, 0
  %54 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 3, 1
  %55 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 3, 1
  br label %56

56:                                               ; preds = %120, %26
  %57 = phi i64 [ %121, %120 ], [ 0, %26 ]
  %58 = icmp slt i64 %57, %53
  br i1 %58, label %59, label %122

59:                                               ; preds = %56
  %60 = add i64 %57, 2
  %61 = call i64 @llvm.smin.i64(i64 %60, i64 %53)
  br label %62

62:                                               ; preds = %118, %59
  %63 = phi i64 [ %119, %118 ], [ 0, %59 ]
  %64 = icmp slt i64 %63, %55
  br i1 %64, label %65, label %120

65:                                               ; preds = %62
  %66 = add i64 %63, 2
  %67 = call i64 @llvm.smin.i64(i64 %66, i64 %55)
  br label %68

68:                                               ; preds = %116, %65
  %69 = phi i64 [ %117, %116 ], [ %57, %65 ]
  %70 = icmp slt i64 %69, %61
  br i1 %70, label %71, label %118

71:                                               ; preds = %68
  br label %72

72:                                               ; preds = %105, %71
  %73 = phi i64 [ %115, %105 ], [ %63, %71 ]
  %74 = icmp slt i64 %73, %67
  br i1 %74, label %75, label %116

75:                                               ; preds = %72
  br label %76

76:                                               ; preds = %103, %75
  %77 = phi i64 [ %104, %103 ], [ 0, %75 ]
  %78 = phi i64 [ %85, %103 ], [ 0, %75 ]
  %79 = icmp slt i64 %77, %54
  br i1 %79, label %80, label %105

80:                                               ; preds = %76
  %81 = add i64 %77, 2
  %82 = call i64 @llvm.smin.i64(i64 %81, i64 %54)
  br label %83

83:                                               ; preds = %87, %80
  %84 = phi i64 [ %102, %87 ], [ %77, %80 ]
  %85 = phi i64 [ %101, %87 ], [ %78, %80 ]
  %86 = icmp slt i64 %84, %82
  br i1 %86, label %87, label %103

87:                                               ; preds = %83
  %88 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 1
  %89 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %52, 4, 0
  %90 = mul i64 %69, %89
  %91 = add i64 %90, %84
  %92 = getelementptr i64, ptr %88, i64 %91
  %93 = load i64, ptr %92, align 4
  %94 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 1
  %95 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %45, 4, 0
  %96 = mul i64 %84, %95
  %97 = add i64 %96, %73
  %98 = getelementptr i64, ptr %94, i64 %97
  %99 = load i64, ptr %98, align 4
  %100 = mul i64 %93, %99
  %101 = add i64 %85, %100
  %102 = add i64 %84, 1
  br label %83

103:                                              ; preds = %83
  %104 = add i64 %77, 2
  br label %76

105:                                              ; preds = %76
  %106 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %38, 1
  %107 = getelementptr i64, ptr %106, i64 %73
  %108 = load i64, ptr %107, align 4
  %109 = add i64 %78, %108
  %110 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %33, 1
  %111 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %33, 4, 0
  %112 = mul i64 %69, %111
  %113 = add i64 %112, %73
  %114 = getelementptr i64, ptr %110, i64 %113
  store i64 %109, ptr %114, align 4
  %115 = add i64 %73, 1
  br label %72

116:                                              ; preds = %72
  %117 = add i64 %69, 1
  br label %68

118:                                              ; preds = %68
  %119 = add i64 %63, 2
  br label %62

120:                                              ; preds = %62
  %121 = add i64 %57, 2
  br label %56

122:                                              ; preds = %56
  ret void
}

define void @_mlir_ciface_fused(ptr %0, ptr %1, ptr %2, ptr %3) {
  %5 = load { ptr, ptr, i64, [2 x i64], [2 x i64] }, ptr %0, align 8
  %6 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 0
  %7 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 1
  %8 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 2
  %9 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 3, 0
  %10 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 3, 1
  %11 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 4, 0
  %12 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %5, 4, 1
  %13 = load { ptr, ptr, i64, [2 x i64], [2 x i64] }, ptr %1, align 8
  %14 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 0
  %15 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 1
  %16 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 2
  %17 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 3, 0
  %18 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 3, 1
  %19 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 4, 0
  %20 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %13, 4, 1
  %21 = load { ptr, ptr, i64, [1 x i64], [1 x i64] }, ptr %2, align 8
  %22 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 0
  %23 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 1
  %24 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 2
  %25 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 3, 0
  %26 = extractvalue { ptr, ptr, i64, [1 x i64], [1 x i64] } %21, 4, 0
  %27 = load { ptr, ptr, i64, [2 x i64], [2 x i64] }, ptr %3, align 8
  %28 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 0
  %29 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 1
  %30 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 2
  %31 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 3, 0
  %32 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 3, 1
  %33 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 4, 0
  %34 = extractvalue { ptr, ptr, i64, [2 x i64], [2 x i64] } %27, 4, 1
  call void @fused(ptr %6, ptr %7, i64 %8, i64 %9, i64 %10, i64 %11, i64 %12, ptr %14, ptr %15, i64 %16, i64 %17, i64 %18, i64 %19, i64 %20, ptr %22, ptr %23, i64 %24, i64 %25, i64 %26, ptr %28, ptr %29, i64 %30, i64 %31, i64 %32, i64 %33, i64 %34)
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i64 @llvm.smin.i64(i64, i64) #0

attributes #0 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}
