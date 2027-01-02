events <- read.csv("data/exercises.csv")
stopifnot(all(events$wait == events$start - events$arrival))
stopifnot(all(events$service == events$finish - events$start))
group <- function(name, method) {
  rows <- subset(events, case_name == name & policy == method)
  rows[order(rows$id), ]
}
e <- group("tie", "expertise")
r <- group("tie", "rotation")
stopifnot(identical(e$wait, c(0L, 4L, 0L)), identical(r$wait, c(0L, 0L, 3L)))
stopifnot(identical(sum(e$service), 12L), identical(sum(r$service), 22L))
idle <- group("idle", "expertise")
stopifnot(nrow(idle) == 1L, idle$start == 19L, idle$finish == 21L, idle$wait == 0L)
for (method in c("expertise", "rotation")) {
  rows <- group("alternating", method)
  stopifnot(nrow(rows) == 4L, all(rows$wait == 0L), all(table(rows$reviewer) == c(2L, 2L)))
}
cat("R verified tie ordering, the idle boundary, and balanced counts on four arrivals.\n")
