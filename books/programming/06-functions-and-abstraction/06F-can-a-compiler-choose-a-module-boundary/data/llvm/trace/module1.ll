declare dso_local void @track(i64, i64)

define dso_local i64 @node_decode(i64 %input) {
entry:
  %weighted = mul i64 %input, 3
  %base = add i64 %weighted, 15
  ret i64 %base
}

define dso_local i64 @node_normalize(i64 %input) {
entry:
  %weighted = mul i64 %input, 5
  %base = add i64 %weighted, 10
  call void @track(i64 1, i64 0)
  %value0 = call i64 @node_decode(i64 %input)
  %combined0 = xor i64 %base, %value0
  ret i64 %combined0
}

define dso_local i64 @node_index(i64 %input) {
entry:
  %weighted = mul i64 %input, 7
  %base = add i64 %weighted, 8
  call void @track(i64 2, i64 1)
  %value0 = call i64 @node_normalize(i64 %input)
  %combined0 = xor i64 %base, %value0
  ret i64 %combined0
}
