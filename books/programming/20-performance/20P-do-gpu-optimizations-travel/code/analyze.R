# Base-R analysis of one source/target pair from one backend.
study_shapes <- data.frame(rows = c(257L, 512L, 509L), cols = c(1023L, 4096L, 4097L))
config_grid <- list(
  cuda = c("c128u1", "c128u2", "c256u1", "c256u2", "c512u1", "c512u2"),
  triton = c("t128w4", "t128w8", "t256w4", "t256w8", "t512w4", "t512w8")
)

# Treat identifiers as labels. Reading 001 and 1 as one number can cause
# a mismatched pair to pass, or two genuinely different runs to collide.
read_trace <- function(path) {
  id <- c("mode", "backend", "gpu", "arch", "device", "toolchain", "driver",
          "run", "config", "phase")
  read.csv(path, stringsAsFactors = FALSE, na.strings = character(),
           colClasses = setNames(rep("character", length(id)), id))
}

validate <- function(d, mode) {
  required <- strsplit("mode backend gpu arch device toolchain driver run rows cols config phase rep launches ms", " ")[[1]]
  if (!identical(names(d), required) || !nrow(d) || anyNA(d))
    stop("incomplete trace or unexpected columns")
  for (field in c("mode", "backend", "gpu", "arch", "device", "toolchain", "driver", "run"))
    if (length(unique(d[[field]])) != 1 || !nzchar(as.character(d[[field]][1])))
      stop(sprintf("missing or mixed metadata: %s", field))
  if (d$mode[1] != mode || !d$backend[1] %in% names(config_grid))
    stop("wrong mode or unknown backend")
  if (mode == "gpu" &&
      (!grepl("^sm_[0-9]+$", d$arch[1]) || !grepl("^[0-9a-f]{32}$", d$device[1])))
    stop("GPU traces require architecture and a device UUID")
  if (!is.numeric(d$ms) || any(!is.finite(d$ms) | d$ms <= 0 | d$ms > 10000) ||
      any(d$launches != 20))
    stop("invalid event samples")
  key <- function(a) with(a, paste(rows, cols, config, phase, rep, sep = "/"))
  grid <- do.call(rbind, lapply(c("tune", "confirm"), function(phase) {
    sample_indices <- seq_len(if (phase == "tune") 5 else 9)
    merge(study_shapes, expand.grid(config = config_grid[[d$backend[1]]], phase = phase,
                                    rep = sample_indices, stringsAsFactors = FALSE), by = NULL)
  }))
  if (anyDuplicated(key(d)) || !setequal(key(d), key(grid)))
    stop("trace does not contain exactly the fixed tuning and confirmation budget")
  d
}

phase_medians <- function(d, phase, r, c) {
  subset <- d[d$phase == phase & d$rows == r & d$cols == c, ]
  tapply(subset$ms, subset$config, median)
}

winner <- function(tune_values) {
  names(tune_values)[order(tune_values, names(tune_values), method = "radix")[1]]
}

# Return -1 for the faster first configuration, +1 for the slower first.
# A difference of at most two percent of the smaller median is a near tie.
comparison_sign <- function(a, b) {
  if (100 * max(a, b) <= 102 * min(a, b)) return(0L)
  if (a < b) -1L else 1L
}

pair_reversals <- function(a, b) {
  if (!identical(names(a), names(b)) || length(a) < 2) stop("incompatible medians")
  signs <- combn(seq_along(a), 2, function(ix) {
    c(comparison_sign(a[ix[1]], a[ix[2]]), comparison_sign(b[ix[1]], b[ix[2]]))
  })
  orderable <- signs[1, ] != 0L & signs[2, ] != 0L
  reversed <- sum(orderable & signs[1, ] != signs[2, ])
  count <- sum(orderable)
  c(total_pairs = ncol(signs), comparable = count, reversed = reversed,
    rate = if (count) reversed / count else NA_real_)
}

compare_traces <- function(source, target, mode = "gpu") {
  if (!mode %in% c("gpu", "fixture")) stop("unsupported measurement mode")
  source <- validate(source, mode)
  target <- validate(target, mode)
  for (field in c("backend", "toolchain"))
    if (source[[field]][1] != target[[field]][1]) stop("backend or toolchain differs")
  if (source$arch[1] == target$arch[1] || source$device[1] == target$device[1])
    stop("two different architectures and devices are required")
  do.call(rbind, lapply(seq_len(nrow(study_shapes)), function(i) {
    r <- study_shapes$rows[i]
    c <- study_shapes$cols[i]
    from <- winner(phase_medians(source, "tune", r, c))
    to <- winner(phase_medians(target, "tune", r, c))
    a <- phase_medians(source, "confirm", r, c)
    b <- phase_medians(target, "confirm", r, c)
    pairs <- pair_reversals(a, b)
    data.frame(mode = mode, backend = source$backend[1], source_gpu = source$gpu[1],
               target_gpu = target$gpu[1], source_arch = source$arch[1],
               target_arch = target$arch[1], rows = r, cols = c,
               source_winner = from, target_winner = to,
               t(pairs), transfer_ms = unname(b[from]), local_ms = unname(b[to]),
               transfer_over_local = unname(b[from] / b[to]),
               target_to_source_over_local = unname(a[to] / a[from]))
  }))
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  mode <- "gpu"
  if (length(args) && args[1] == "--fixture") {
    mode <- "fixture"
    args <- args[-1]
  }
  if (length(args) != 2L) stop("usage: Rscript analyze.R [--fixture] SOURCE.csv TARGET.csv")
  traces <- lapply(args, read_trace)
  write.csv(compare_traces(traces[[1]], traces[[2]], mode), row.names = FALSE)
}
