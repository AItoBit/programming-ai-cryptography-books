args <- commandArgs(trailingOnly = TRUE)
d <- read.csv(args[1], stringsAsFactors = FALSE)
e <- read.csv(args[2], stringsAsFactors = FALSE)
stopifnot(nrow(d) == 160, !anyDuplicated(d$episode), all(e$episode %in% d$episode))
observed_failure <- d$episode %in% e$episode[e$event == "failure"]
stopifnot(all(observed_failure == (d$failure == 1)))
f <- d[d$failure == 1, ]
scores <- data.frame(
    method = c("latest_event", "paired_intervention"),
    episodes = nrow(f),
    busy = c(sum(f$latest == "busy"), sum(f$diagnosed == "busy")),
    warning = c(sum(f$latest == "warning"), sum(f$diagnosed == "warning"))
)
counts <- colSums(f[c("warning_clears", "busy_clears", "shared_clears",
                     "local_clears", "both_inputs_clear")])
stopifnot(nrow(f) == 120, identical(as.integer(scores$busy), c(20L,120L)),
          identical(as.integer(counts), c(0L,120L,40L,40L,120L)))
dual <- f[f$shared == 1 & f$local == 1, ]
stopifnot(nrow(dual) == 40, !any(dual$shared_clears == 1), all(dual$both_inputs_clear == 1))
write.csv(scores, args[3], row.names = FALSE)
print(scores, row.names = FALSE)
print(counts)
cat("160 episodes; 120 failures; all intervention counts match the prespecified model\n")
