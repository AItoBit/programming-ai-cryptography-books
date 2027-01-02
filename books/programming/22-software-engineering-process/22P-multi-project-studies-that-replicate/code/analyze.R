weekday_seconds <- function(start, end) {
  stopifnot(start >= 0, end >= start)
  days <- seq.int(start %/% 86400, end %/% 86400)
  business_days <- days[((days + 4) %% 7) %in% 1:5]
  sum(pmax(0, pmin(end, (business_days + 1) * 86400) - pmax(start, business_days * 86400)))
}

verify <- function(raw, durations) {
  stopifnot(!anyDuplicated(raw[c("project", "number")]))
  matches <- match(paste(raw$project, raw$number), paste(durations$project, durations$number))
  stopifnot(!anyNA(matches), nrow(raw) == nrow(durations))
  windows <- durations[matches, ]
  independent <- mapply(weekday_seconds, raw$opened_utc, raw$first_review_utc)
  stopifnot(all(windows$elapsed_seconds == raw$first_review_utc - raw$opened_utc))
  stopifnot(all(windows$weekday_seconds == independent))
  stopifnot(all(independent >= 0), all(independent <= windows$elapsed_seconds))
  windows
}

invisible(verify(read.csv("code/fixtures.csv"), read.csv("code/expected-fixtures.csv")))
raw <- read.csv("data/delays.csv")
durations <- verify(raw, read.csv("data/durations.csv"))
audit <- read.csv("data/disposition.csv")
manifest <- read.csv("code/cohorts.csv")
stopifnot(nrow(audit) == sum(manifest$last - manifest$first + 1))
stopifnot(!anyDuplicated(audit[c("project", "number")]))
included <- subset(audit, disposition == "included")
stopifnot(setequal(paste(raw$project, raw$number), paste(included$project, included$number)))
for (i in seq_len(nrow(manifest))) {
  seen <- sort(audit$number[audit$project == manifest$project[i]])
  stopifnot(identical(seen, seq.int(manifest$first[i], manifest$last[i])))
}
stopifnot(setequal(durations$project, manifest$project))
set.seed(2205, kind="Mersenne-Twister", sample.kind="Rejection")
summary <- do.call(rbind, lapply(split(durations, durations$project), function(rows) {
  delta <- (rows$elapsed_seconds - rows$weekday_seconds) / 3600
  boot <- replicate(2500, median(delta[base::sample.int(length(delta), replace=TRUE)]))
  limits <- quantile(boot, c(.025, .975), type=7, names=FALSE)
  data.frame(project=rows$project[1], n=nrow(rows),
             excluded=sum(audit$project == rows$project[1])-nrow(rows),
             calendar=median(rows$elapsed_seconds)/3600,
             weekday=median(rows$weekday_seconds)/3600,
             median_removed=median(delta), low=limits[1], high=limits[2],
             changed=sum(delta > 0))
}))
print(summary, row.names=FALSE, digits=4)
write.csv(summary, "data/summary.csv", row.names=FALSE)
write.csv(as.data.frame(table(audit$project, audit$disposition)), "data/exclusions.csv", row.names=FALSE)
