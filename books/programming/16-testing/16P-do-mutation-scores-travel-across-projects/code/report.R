args <- commandArgs(trailingOnly = TRUE)
d <- read.csv(args[1], stringsAsFactors = FALSE)
stopifnot(nrow(d) == 64, all(d$inventory > d$proved_equivalent))
d$inclusive <- d$killed / d$inventory
d$adjusted <- d$killed / (d$inventory - d$proved_equivalent)
stopifnot(all(d$inclusive <= d$adjusted))
report <- do.call(rbind, lapply(split(d, list(d$family, d$tier, d$budget), drop = TRUE), function(x) {
  data.frame(family = x$family[1], tier = x$tier[1], budget = x$budget[1],
             min_tests = min(x$tests), max_tests = max(x$tests),
             raw_min = min(x$inclusive), raw_median = median(x$inclusive), raw_max = max(x$inclusive),
             adjusted_min = min(x$adjusted), adjusted_median = median(x$adjusted),
             adjusted_max = max(x$adjusted))
}))
stopifnot(nrow(report) == 16, all(d$adjusted[d$budget == "all"] == 1))
write.csv(report, args[2], row.names = FALSE)
print(report, row.names = FALSE)
cat("Verified 64 budget scores across four case orders\n")
