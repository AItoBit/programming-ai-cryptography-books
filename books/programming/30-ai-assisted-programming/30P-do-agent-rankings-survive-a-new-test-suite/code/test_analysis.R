source("code/analyze.R")
s <- read.csv("data/scores.csv")
t <- analyze(s)
stopifnot(nrow(t) == 3L, all(t$lower <= t$upper))
a <- t[t$agent == "lower_first", ]
b <- t[t$agent == "upper_first", ]
stopifnot(a$rank_a < b$rank_a, a$rank_b > b$rank_b)
stopifnot(all(t$count_a == c(12, 24, 17)), all(t$count_b == c(12, 8, 24)))
stopifnot(identical(2 * rank(-c(5, 2, 2), ties.method="average"), c(2, 5, 5)))
stopifnot(identical(t, analyze(s[rev(seq_len(nrow(s))), ])))
invalid <- try(analyze(s[-1, ]), silent=TRUE)
stopifnot(inherits(invalid, "try-error"))
reverse <- s
reverse$suite_a <- s$suite_b
reverse$suite_b <- s$suite_a
r <- analyze(reverse)
stopifnot(all(r$delta == -t$delta), all(r$lower == -t$upper), all(r$upper == -t$lower))
cat("PASS: paired grid, reversal, and swap symmetry of bootstrap intervals\n")
