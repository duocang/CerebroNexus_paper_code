#!/usr/bin/env Rscript
# Check the results of every measuring suite against the rules of results.R (STANDARDS.md section 4): measuring
# code unchanged since its contract was fixed, only results of the current contract, one result set; and that every
# topic is either such a suite or listed in other_topics.tsv (frozen, or keeping no measurements).
#
#   Rscript topics/_shared/check_results.R [topic/suite ...]   check (default: every suite in harness.tsv and
#                                                              every topic); exit 1 when a rule is broken
#   Rscript topics/_shared/check_results.R --has topic/suite   exit 0 when the suite passes and has results,
#                                                              3 when it passes and has none, 1 otherwise
#   Rscript topics/_shared/check_results.R --fingerprint topic/suite   the fingerprint its files give now
args_all <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub(
  "^--file=",
  "",
  grep("^--file=", args_all, value = TRUE)[[1L]]
)))
source(file.path(here, "results.R"))
args <- commandArgs(trailingOnly = TRUE)

if (length(args) == 2L && args[[1L]] == "--fingerprint") {
  reg <- read_registry(file.path(here, "harness.tsv"))
  row <- reg[reg$id == args[[2L]], , drop = FALSE]
  if (!nrow(row)) {
    stop("not in harness.tsv: ", args[[2L]], call. = FALSE)
  }
  cat(
    harness_fingerprint(file.path(topics_root(), row$topic), row$harness),
    "\n"
  )
  quit(save = "no", status = 0L)
}

has <- length(args) == 2L && args[[1L]] == "--has"
ids <- if (has) {
  args[[2L]]
} else if (length(args)) {
  args
} else {
  NULL
}
res <- check_registry(ids = ids)
bad <- FALSE
if (is.null(ids)) {
  tp <- check_topics()
  if (length(tp)) {
    bad <- TRUE
    cat("FAIL topics\n")
    cat(paste0("  - ", tp, "\n"), sep = "")
  }
}
for (r in res) {
  if (length(r$problems)) {
    bad <- TRUE
    cat(sprintf("FAIL %s\n", r$id))
    cat(paste0("  - ", r$problems, "\n"), sep = "")
  } else if (!length(r$runs)) {
    cat(sprintf(
      "ok   %s: no results of its contract yet (measure first)\n",
      r$id
    ))
  } else {
    cat(sprintf(
      "ok   %s: %s%s\n",
      r$id,
      paste(basename(r$runs), collapse = ", "),
      if (length(r$noise)) {
        sprintf(" (noise: %s)", paste(basename(r$noise), collapse = ", "))
      } else {
        ""
      }
    ))
  }
}
status <- if (bad) {
  1L
} else if (has && !length(res[[1L]]$runs)) {
  3L
} else {
  0L
}
quit(save = "no", status = status)
