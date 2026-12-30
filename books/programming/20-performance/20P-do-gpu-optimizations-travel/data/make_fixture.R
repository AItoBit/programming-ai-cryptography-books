# Synthetic input for testing the analyzer. These values are never GPU samples.
source("code/analyze.R")

fixture_trace <- function(reversed = FALSE, backend = "cuda") {
  records <- do.call(rbind, lapply(c("tune", "confirm"), function(phase) {
    merge(study_shapes, expand.grid(config = config_grid[[backend]], phase = phase,
                                    rep = seq_len(if (phase == "tune") 5 else 9),
                                    stringsAsFactors = FALSE), by = NULL)
  }))
  config <- match(records$config, config_grid[[backend]])
  if (reversed) config <- 7L - config
  label <- if (reversed) "B" else "A"
  data.frame(mode = "fixture", backend = backend, gpu = paste("Synthetic", label),
             arch = paste0("fixture-", label), device = paste0("fake-", label),
             toolchain = "fixture-v1", driver = "none", run = paste0("fixture-", label),
             records, launches = 20L, ms = config + (records$rep - 1L) / 1000)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 1L) stop("usage: Rscript data/make_fixture.R OUTPUT_DIR")
  dir.create(args[1], recursive = TRUE, showWarnings = FALSE)
  write.csv(fixture_trace(), file.path(args[1], "source.csv"), row.names = FALSE)
  write.csv(fixture_trace(TRUE), file.path(args[1], "target.csv"), row.names = FALSE)
  write.csv(fixture_trace(backend = "triton"), file.path(args[1], "source-triton.csv"), row.names = FALSE)
  write.csv(fixture_trace(TRUE, "triton"), file.path(args[1], "target-triton.csv"), row.names = FALSE)
}
