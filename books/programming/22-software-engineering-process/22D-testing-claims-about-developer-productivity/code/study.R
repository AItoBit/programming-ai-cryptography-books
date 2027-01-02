# Base R independent generator, matcher and paired summaries.
generate <- function(scenario, seed) {
  stopifnot(seed >= 1, scenario %in% c("observed", "hidden", "no_overlap"))
  state <- as.numeric(seed)
  draw <- function() {
    state <<- (16807 * state) %% 2147483647
    state
  }
  blocks <- lapply(0:3, function(tier) {
    offset <- 0:15
    priority <- pre <- trend <- numeric(16)
    for (j in seq_along(offset)) {
      priority[j] <- draw()
      pre[j] <- 96 + 14 * tier + draw() %% 19
      trend[j] <- 3 + 5 * tier + draw() %% 7 - 3
    }
    hidden <- offset %% 2
    quota <- if (scenario == "no_overlap" && tier == 3) 16 else 2 * (tier + 1)
    rank <- order(if (scenario == "hidden") -hidden else 0 * offset, priority, offset)
    treated <- integer(16)
    treated[rank[seq_len(quota)]] <- 1L
    untreated_post <- pre + trend + if (scenario == "hidden") 12 * hidden else 0
    data.frame(id=16 * tier + offset, tier, treated, pre, post=untreated_post + 8 * treated, untreated_post)
  })
  do.call(rbind, blocks)
}

estimate <- function(projects) {
  stopifnot(!anyDuplicated(projects$id), all(projects$tier %in% 0:3), all(projects$treated %in% 0:1))
  t <- projects[projects$treated == 1, ]
  t <- t[order(t$id), ]
  c <- projects[projects$treated == 0, ]
  stopifnot(nrow(t) > 0, nrow(c) > 0)
  names <- c("treated", "controls", "treated_change", "control_change", "all_effect",
             "matched", "pair_delta", "matched_effect", "baseline_distance")
  result <- setNames(c(nrow(t), nrow(c), sum(t$post - t$pre), sum(c$post - c$pre),
                       sum(t$post - t$untreated_post), 0, 0, 0, 0), names)
  for (i in seq_len(nrow(t))) {
    allowed <- which(c$tier == t$tier[i])
    if (!length(allowed)) next
    distance <- abs(c$pre[allowed] - t$pre[i])
    best <- allowed[order(distance, c$id[allowed])[1]]
    result["matched"] <- result["matched"] + 1
    result["pair_delta"] <- result["pair_delta"] + (t$post[i] - t$pre[i]) - (c$post[best] - c$pre[best])
    result["matched_effect"] <- result["matched_effect"] + t$post[i] - t$untreated_post[i]
    result["baseline_distance"] <- result["baseline_distance"] + abs(t$pre[i] - c$pre[best])
    c <- c[-best, , drop=FALSE]
  }
  result
}

checks <- function() {
  tiny <- data.frame(id=c(1, 3, 2, 4, 5), tier=c(0, 0, 0, 1, 2),
                     treated=c(1, 0, 0, 1, 0), pre=c(10, 12, 8, 10, 10),
                     post=c(20, 15, 11, 21, 10), untreated_post=c(13, 15, 11, 14, 10))
  stopifnot(all(estimate(tiny) == c(2, 3, 21, 6, 14, 1, 7, 7, 2)))
  hidden <- data.frame(id=1:2, tier=c(0,0), treated=c(1,0), pre=c(5,5),
                       post=c(22,8), untreated_post=c(14,8))
  stopifnot(all(estimate(hidden)[c("pair_delta", "matched_effect")] == c(14,8)))
  stopifnot(inherits(try(estimate(tiny[1, , drop=FALSE]), silent=TRUE), "try-error"))
  for (scenario in c("observed", "hidden", "no_overlap")) {
    needed <- if (scenario == "no_overlap") 12 else 20
    stopifnot(estimate(generate(scenario, 20))[["matched"]] == needed)
  }
}
checks()

cohorts <- expand.grid(seed=1:40, scenario=c("observed", "hidden", "no_overlap"), stringsAsFactors=FALSE)
summary <- do.call(rbind, lapply(seq_len(nrow(cohorts)), function(i) {
  s <- cohorts$scenario[i]
  seed <- cohorts$seed[i]
  data.frame(scenario=s, seed=seed, as.list(estimate(generate(s, seed))))
}))
oracle <- read.csv("data/python-summary.csv")
stopifnot(identical(names(summary), names(oracle)), identical(summary$scenario, oracle$scenario))
stopifnot(all(as.matrix(summary[-1]) == as.matrix(oracle[-1])))
cat("R independently generated and matched all 120 panels. Every exact aggregate agrees with Python.\n")
write.csv(summary, "data/r-summary.csv", row.names=FALSE)
set.seed(2204, kind="Mersenne-Twister", sample.kind="Rejection")
metrics <- function(panel_set) {
  truth <- panel_set$all_effect / panel_set$treated
  prepost <- panel_set$treated_change / panel_set$treated - truth
  unmatched <- prepost - panel_set$control_change / panel_set$controls
  matched <- panel_set$pair_delta / panel_set$matched - panel_set$matched_effect / panel_set$matched
  ci <- function(values) {
    boot <- replicate(3000, mean(sample(values, length(values), replace=TRUE)))
    unname(quantile(boot, c(.025, .975), type=7))
  }
  bounds <- ci(matched)
  data.frame(scenario=panel_set$scenario[1], retained=mean(panel_set$matched/panel_set$treated),
             prepost_bias=mean(prepost), unmatched_bias=mean(unmatched),
             matched_bias=mean(matched), low=bounds[1], high=bounds[2],
             baseline_gap=mean(panel_set$baseline_distance / panel_set$matched))
}
bias <- do.call(rbind, lapply(split(summary, summary$scenario), metrics))
stopifnot(all(is.finite(as.matrix(bias[-1]))))
write.csv(bias, "data/bias.csv", row.names=FALSE)
print(bias, digits=4, row.names=FALSE)
