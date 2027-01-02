summary <- read.csv(commandArgs(trailingOnly=TRUE)[1])
events <- read.csv("data/events.csv")
stopifnot(nrow(summary) == 180L, all(summary$reviews == 96L))
stopifnot(all(summary$load_a + summary$load_b == summary$reviews))
key <- c("scenario", "seed")
stopifnot(!anyDuplicated(summary[c(key, "policy")]))
analysis <- function(group) {
  e <- subset(group, policy == "expertise")
  r <- subset(group, policy == "rotation")
  rows <- merge(e, r, by=key, suffixes=c("_e", "_r"))
  rows <- rows[order(rows$seed), ]
  stopifnot(nrow(rows) == 30L, identical(as.integer(rows$seed), 1:30))
  delta <- (rows$total_wait_e - rows$total_wait_r) / rows$reviews_e
  bootstrap <- replicate(4000, mean(sample(delta, length(delta), replace=TRUE)))
  bounds <- quantile(bootstrap, c(0.025, 0.975), type=7, names=FALSE)
  waits <- subset(events, scenario == rows$scenario[1])
  p90 <- function(p) unname(quantile(waits$wait[waits$policy == p], .90, type=7))
  data.frame(scenario=rows$scenario[1], rotation_mean=mean(rows$total_wait_r/rows$reviews_r),
             expertise_mean=mean(rows$total_wait_e/rows$reviews_e),
             mean_delta=mean(delta), low=bounds[1], high=bounds[2],
             rotation_p90=p90("rotation"), expertise_p90=p90("expertise"),
             rotation_review_gap=mean(abs(rows$load_a_r - rows$load_b_r)),
             expertise_review_gap=mean(abs(rows$load_a_e - rows$load_b_e)),
             rotation_busy_gap=mean(abs(rows$busy_a_r - rows$busy_b_r)),
             expertise_busy_gap=mean(abs(rows$busy_a_e - rows$busy_b_e)))
}
set.seed(2201, kind="Mersenne-Twister", sample.kind="Rejection")
results <- do.call(rbind, lapply(split(summary, summary$scenario), analysis))
stopifnot(all(results$low <= results$high), all(is.finite(as.matrix(results[-1]))))
write.csv(results, "data/paired.csv", row.names=FALSE)
print(results, row.names=FALSE, digits=4)
