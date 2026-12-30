# A deployment decision in common integer ticks. The threshold is strictly
# positive: equality of total costs does not pay back the search yet.
first_win <- function(search, imported, retuned) {
  for (x in list(search, imported, retuned)) {
    if (!is.numeric(x) || length(x) != 1L || !is.finite(x) ||
        x < 0 || x > 2^25 || x != floor(x))
      stop("expected a whole number of ticks between 0 and 2^25")
  }
  if (imported == 0 || retuned == 0) stop("launch times must be positive")
  if (imported <= retuned) return(Inf)
  saving <- as.double(imported) - retuned
  n <- floor(as.double(search) / saving) + 1
  # The products use binary64. Both are exactly representable in this domain.
  stopifnot((n - 1) * saving <= search, n * saving > search)
  n
}

# These artificial vectors use the same winner in tuning and confirmation
# for each individual device. Keep the two devices' configuration IDs aligned.
decision_example <- function(source, target, search) {
  if (length(source) != 6L || length(target) != 6L) stop("six settings required")
  names(source) <- names(target) <- letters[1:6]
  u <- winner(source)
  v <- winner(target)
  c(pair_reversals(source, target),
    ratio = unname(target[u] / target[v]),
    first_win = first_win(search, target[u], target[v]))
}

if (sys.nframe() == 0L) {
  source("code/analyze.R")
  a <- c(10, 20, 30, 40, 50, 60)
  print(rbind(stable_top = decision_example(a, c(10, 60, 50, 40, 30, 20), 100),
              top_swap = decision_example(a, c(20, 10, 30, 40, 50, 60), 100)))
}
