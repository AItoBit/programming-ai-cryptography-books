declare dso_local i64 @node_decode(i64)

declare dso_local i64 @node_index(i64)

define dso_local i64 @node_lookup(i64 %input) {
entry:
  %weighted = mul i64 %input, 11
  %base = add i64 %weighted, 9
  %value0 = call i64 @node_decode(i64 %input)
  %combined0 = xor i64 %base, %value0
  ret i64 %combined0
}

define dso_local i64 @node_combine(i64 %input) {
entry:
  %weighted = mul i64 %input, 13
  %base = add i64 %weighted, 5
  %value0 = call i64 @node_lookup(i64 %input)
  %combined0 = xor i64 %base, %value0
  %value1 = call i64 @node_index(i64 %input)
  %combined1 = xor i64 %combined0, %value1
  ret i64 %combined1
}

define dso_local i64 @node_format(i64 %input) {
entry:
  %weighted = mul i64 %input, 17
  %base = add i64 %weighted, 6
  %value0 = call i64 @node_combine(i64 %input)
  %combined0 = xor i64 %base, %value0
  %value1 = call i64 @node_lookup(i64 %input)
  %combined1 = xor i64 %combined0, %value1
  ret i64 %combined1
}
