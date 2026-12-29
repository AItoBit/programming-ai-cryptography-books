source("code/analyze.R")
source("data/make_fixture.R")

expect_error <- function(code) stopifnot(inherits(try(force(code), silent = TRUE), "try-error"))
a <- fixture_trace()
b <- fixture_trace(TRUE)

# Exercise 1. The design has an exact 90/162 budget on each device/backend.
stopifnot(nrow(a) == 252L, sum(a$phase == "tune") == 90L, sum(a$phase == "confirm") == 162L)
expect_error(compare_traces(a[-1, ], b, "fixture"))
expect_error(compare_traces(rbind(a, a[1, ]), b, "fixture"))
expect_error(compare_traces(a, b))

# Exercise 2. This near tie is removed from the denominator on at least one device.
a_small <- c(x = 100, y = 101, z = 200)
b_small <- c(x = 200, y = 150, z = 100)
stopifnot(all(pair_reversals(a_small, b_small) == c(3, 2, 2, 1)))
stopifnot(is.na(pair_reversals(c(x = 100, y = 101), c(x = 102, y = 100))["rate"]))

# Exercise 3. All pairs reverse and the transfer is near six times slower.
result <- compare_traces(a, b, "fixture")
stopifnot(nrow(result) == 3L, all(result$rate == 1), all(result$reversed == 15),
          all(result$source_winner == "c128u1"), all(result$target_winner == "c512u2"),
          max(abs(result$transfer_over_local - (6.004 / 1.004))) < 1e-12)
expect_error(compare_traces(a, a, "fixture"))

# Exercise 4. Noise can favor the transferred choice on confirmation.
changed <- b
changed$ms[changed$config == "c128u1" & changed$phase == "confirm"] <- 0.8
delta <- compare_traces(a, changed, "fixture")
stopifnot(all(delta$target_winner == "c512u2"), all(delta$transfer_over_local < 1))
cat("PASS: four worked R exercises, fixed budget and provenance guards\n")
