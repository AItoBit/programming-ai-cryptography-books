# Report CUDA and Triton together only after verifying that they used the same two devices.
source("code/analyze.R")

compare_study <- function(source_cuda, target_cuda, source_triton, target_triton, mode = "gpu") {
  traces <- lapply(list(source_cuda, target_cuda, source_triton, target_triton), validate, mode = mode)
  expected_backends <- c("cuda", "cuda", "triton", "triton")
  if (!identical(vapply(traces, function(trace) trace$backend[1], character(1)), expected_backends))
    stop("expected CUDA source/target, then Triton source/target")
  for (i in seq_len(2L)) {
    for (field in c("gpu", "arch", "device", "driver", "run")) {
      if (traces[[i]][[field]][1] != traces[[i + 2L]][[field]][1])
        stop(sprintf("mismatched %s on device %d between CUDA and Triton", field, i))
    }
  }
  if (traces[[1]]$run[1] == traces[[2]]$run[1])
    stop("source and target must have distinct run identifiers")
  rbind(compare_traces(traces[[1]], traces[[2]], mode),
        compare_traces(traces[[3]], traces[[4]], mode))
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  mode <- "gpu"
  if (length(args) && args[1] == "--fixture") {
    mode <- "fixture"
    args <- args[-1]
  }
  if (length(args) != 4L)
    stop("usage: Rscript code/analyze_study.R [--fixture] CUDA_SOURCE CUDA_TARGET TRITON_SOURCE TRITON_TARGET")
  traces <- lapply(args, function(path) read.csv(path, stringsAsFactors = FALSE,
                                                 colClasses = c(device = "character")))
  write.csv(do.call(compare_study, c(traces, list(mode = mode))), row.names = FALSE)
}
