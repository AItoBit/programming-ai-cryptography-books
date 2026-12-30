source("code/analyze_study.R")
source("data/make_fixture.R")

expect_error <- function(code, text) {
  result <- tryCatch(force(code), error = identity)
  stopifnot(inherits(result, "error"), grepl(text, conditionMessage(result), fixed = TRUE))
}
a <- fixture_trace()
b <- fixture_trace(TRUE)
ta <- fixture_trace(backend = "triton")
tb <- fixture_trace(TRUE, "triton")
out <- compare_study(a, b, ta, tb, "fixture")
stopifnot(nrow(out) == 6L, all(table(out$backend) == 3L),
          all(out$mode == "fixture"), all(out$reversed == 15L), all(out$comparable == 15L))
expect_error(compare_study(a, b, ta, tb), "wrong mode")
expect_error(compare_study(a, b, tb, ta, "fixture"), "mismatched gpu")
expect_error(compare_study(ta, tb, a, b, "fixture"), "expected CUDA source/target")
for (field in c("gpu", "arch", "device", "driver", "run")) {
  mismatched <- tb
  mismatched[[field]] <- paste0(mismatched[[field]], "-other")
  expect_error(compare_study(a, b, ta, mismatched, "fixture"), paste("mismatched", field))
}
b$run <- tb$run <- a$run
expect_error(compare_study(a, b, ta, tb, "fixture"), "distinct run identifiers")
# The collectors allow digit-only run identifiers. Check the actual CSV path.
roundtrip <- function(trace, run_id) {
  trace$run <- run_id
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  write.csv(trace, path, row.names = FALSE)
  read_trace(path)
}
first <- roundtrip(a, "001")
second <- roundtrip(b, "1")
stopifnot(identical(first$run[1], "001"), identical(second$run[1], "1"))
expect_error(validate_device_pair(first, roundtrip(ta, "1"), "fixture"), "mismatched run")
stopifnot(nrow(compare_study(first, second, roundtrip(ta, "001"),
                             roundtrip(tb, "1"), "fixture")) == 6L)
cat("PASS: complete four-trace study, identity pairing and provenance rejection cases\n")
