# 05D · Sparse Tensors With a Dense Meaning

Page 9 and languages.json require Lean 4 and Julia. Rows.jl implements one-based compressed rows for rank-two integer tensors. check.jl exercises both round trips, rejects malformed structures and compares the result against Julia's standard SparseArrays CSC implementation. The pinned test runtime was Julia 1.12.5 with one thread.

```sh
julia --startup-file=no --threads=1 code/check.jl /tmp/05D-storage.csv
cmp /tmp/05D-storage.csv data/storage.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

The run passed 2,576 assertions and verified twelve storage fixtures. The measured quantities are compact array payload and Julia Base.summarysize, not time or process RSS. The Lean 4.19.0 models prove dense and indexed row round trips, strict index ordering, boundedness and explicit row acceptance. They do not verify Julia's allocator or the external pointer-array implementation. Verso v4.19.0-patch1, ReportLab 4.4.10 and pdftotext build and check the editions.

