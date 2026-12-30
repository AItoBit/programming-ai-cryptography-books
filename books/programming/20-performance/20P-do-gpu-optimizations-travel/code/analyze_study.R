# Report CUDA and Triton together only after verifying that they used the same two devices.
source("code/analyze.R")

validate_device_pair <- function(cuda, triton, mode = "gpu") {
  cuda <- validate(cuda, mode)
  triton <- validate(triton, mode)
  if (cuda$backend[1] != "cuda" || triton$backend[1] != "triton")
    stop("expected CUDA source/target, then Triton source/target")
  for (field in c("gpu", "arch", "device", "driver", "run")) {
    if (cuda[[field]][1] != triton[[field]][1])
      stop(sprintf("mismatched %s between CUDA and Triton", field))
  }
  invisible(TRUE)
}

read_trace <- function(path) read.csv(path, stringsAsFactors = FALSE,
                                     colClasses = c(device = "character"))

compare_study <- function(source_cuda, target_cuda, source_triton, target_triton, mode = "gpu") {
  traces <- list(source_cuda, target_cuda, source_triton, target_triton)
  validate_device_pair(traces[[1]], traces[[3]], mode)
  validate_device_pair(traces[[2]], traces[[4]], mode)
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
  traces <- lapply(args, read_trace)
  write.csv(do.call(compare_study, c(traces, list(mode = mode))), row.names = FALSE)
}
