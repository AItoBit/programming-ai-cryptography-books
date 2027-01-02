source("code/analyze.R")
source("code/decision.R")
a <- c(10, 20, 30, 40, 50, 60)
stable <- decision_example(a, c(10, 60, 50, 40, 30, 20), 100)
swapped <- decision_example(a, c(20, 10, 30, 40, 50, 60), 100)
stopifnot(all(stable == c(15, 15, 10, 10/15, 1, Inf)),
          all(swapped == c(15, 15, 1, 1/15, 2, 11)),
          first_win(0, 5, 3) == 1, first_win(7, 5, 3) == 4,
          first_win(2^25, 2L, 1L) == 2^25 + 1,
          is.infinite(first_win(1, 1, 2)))
for (x in list(NA_real_, Inf, -1, 2^25+1, 0.1, c(1,2), "3", NULL)) {
  stopifnot(inherits(try(first_win(x, 2, 1), silent = TRUE), "try-error"))
}
stopifnot(inherits(try(first_win(10, 0, 3), silent = TRUE), "try-error"))
# Independent bounded oracle. A positive integer saving is at least one tick.
for (cost in 0:40) for (a in 1:12) for (b in 1:12) {
  n <- seq_len(cost + 1)
  wins <- n[cost + n * b < n * a]
  expected <- if (length(wins)) wins[1] else Inf
  stopifnot(first_win(cost, a, b) == expected)
}
cat("PASS: synthetic counterexamples, boundary checks and 5904 exhaustive decisions\n")
