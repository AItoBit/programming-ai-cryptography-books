declare dso_local i64 @node_index(i64)

declare dso_local i64 @node_combine(i64)

declare dso_local i64 @node_format(i64)


@counts = internal global [36 x i64] zeroinitializer
define dso_local void @track(i64 %from, i64 %to) {
  %row = mul i64 %from, 6
  %index = add i64 %row, %to
  %cell = getelementptr [36 x i64], ptr @counts, i64 0, i64 %index
  %old = load i64, ptr %cell
  %new = add i64 %old, 1
  store i64 %new, ptr %cell
  ret void
}
define dso_local i64 @count(i64 %index) {
  %cell = getelementptr [36 x i64], ptr @counts, i64 0, i64 %index
  %value = load i64, ptr %cell
  ret i64 %value
}


define dso_local i64 @work(i64 %size, i64 %seed, i64 %mode) {
entry:
  br label %body
body:
  %i = phi i64 [0, %entry], [%next, %join]
  %total = phi i64 [0, %entry], [%sum, %join]
  %finished = icmp eq i64 %i, %size
  br i1 %finished, label %done, label %dispatch
dispatch:
  %mixed = icmp eq i64 %mode, 3
  %variant = urem i64 %i, 3
  %root = select i1 %mixed, i64 %variant, i64 %mode
  %triple = mul i64 %i, 3
  %input = add i64 %triple, %seed
  switch i64 %root, label %bad [ i64 0, label %root0
                                i64 1, label %root1
                                i64 2, label %root2 ]

root0:
  %answer0 = call i64 @node_index(i64 %input)
  br label %join

root1:
  %answer1 = call i64 @node_combine(i64 %input)
  br label %join

root2:
  %answer2 = call i64 @node_format(i64 %input)
  br label %join

join:
  %answer = phi i64 [%answer0, %root0], [%answer1, %root1], [%answer2, %root2]
  %sum = add i64 %total, %answer
  %next = add i64 %i, 1
  br label %body
bad:
  unreachable
done:
  ret i64 %total
}
