# Paired task bootstrap with both suite outcomes carried together.
analyze <- function(scores, repeats = 1999L, seed = 301L) {
  if (anyNA(scores) || anyDuplicated(scores[c("task", "agent")]) ||
      !all(scores$suite_a %in% 0:1) || !all(scores$suite_b %in% 0:1) ||
      length(unique(scores$attempt_cap)) != 1L || !nrow(scores) ||
      any(scores$accepted_attempt < 1 | scores$accepted_attempt > scores$attempt_cap))
    stop("invalid paired score rows")
  ids <- sort(unique(scores$task))
  agents <- sort(unique(scores$agent))
  if (nrow(scores) != length(ids) * length(agents))
    stop("incomplete paired grid")
  if (length(ids) < 2L || repeats < 1L) stop("insufficient bootstrap input")
  locate <- cbind(match(scores$task, ids), match(scores$agent, agents))
  a <- b <- matrix(0, nrow=length(ids), ncol=length(agents))
  a[locate] <- scores$suite_a
  b[locate] <- scores$suite_b
  ranks <- function(m, rows) rank(-colMeans(m[rows, , drop=FALSE]), ties.method="average")
  set.seed(seed)
  lev <- replicate(repeats, {
    idx <- sample.int(length(ids), replace=TRUE)
    ranks(b, idx) - ranks(a, idx)
  })
  interval <- t(apply(lev, 1L, quantile, probs=c(.025,.975), type=7))
  data.frame(agent=agents, count_a=colSums(a), count_b=colSums(b),
             rank_a=ranks(a, seq_along(ids)), rank_b=ranks(b, seq_along(ids)),
             delta=ranks(b, seq_along(ids))-ranks(a, seq_along(ids)),
             lower=interval[,1], upper=interval[,2], row.names=NULL)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly=TRUE)
  if (length(args) != 2L) stop("usage: Rscript code/analyze.R SCORES.csv SUMMARY.csv")
  s <- read.csv(args[1], stringsAsFactors=FALSE, colClasses=c(blind="character"))
  write.csv(analyze(s), args[2], row.names=FALSE)
}
