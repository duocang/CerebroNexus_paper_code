#!/usr/bin/env Rscript
# Draw the runs of one comparison in one figure: every page and action, one colour per revision.
#
#   Rscript topics/viewer_performance/scripts/pages/plot.R [RUN ...] [--out FILE.pdf] [--metric NAME] [--threshold MS[,MS]] [--allow-font-substitute]
#
# Without RUN the current result set of results/pages/ is drawn (topics/_shared/results.R: the runs of the newest
# --baseline run of the current contract, with measuring code unchanged). RUN is a folder name under
# topics/viewer_performance/results/pages/ or a path to a run folder; it must be of the current contract, and
# several RUNs must have been measured together (one --baseline run): a figure never puts runs of different
# harnesses, machines or days side by side. On the KPI the start rows are timed from the launch of R, the initial
# visit is left out (lib.R, unlike_visits), and a median below one frame is drawn open.
# The legend names each run by its CerebroNexus version, adding the date when two runs share a version
# (and the start time when they share the date too). Runs are drawn by version, then date. --metric is a column of
# pages.tsv (default visual_complete_ms; e.g. server_busy_ms, r_peak_mib). Writes a PDF and a PNG
# (default topics/viewer_performance/figures/viewer-performance.pdf / .png), 170 mm wide, Arial 7 pt, as the
# Genome Biology rules in topics/expression_backends/scripts/rebuild-figures.R. --allow-font-substitute
# draws a draft with another sans font when Arial and Helvetica are not installed. --threshold draws dashed
# response-time limits in ms (default 1000, i.e. 1 s; e.g. 100,1000 for 0.1 s and 1 s; none to leave them out).
args_all <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub(
  "^--file=",
  "",
  grep("^--file=", args_all, value = TRUE)[[1L]]
)))
source(file.path(here, "lib.R"))
args <- commandArgs(trailingOnly = TRUE)
take <- function(flag, default) {
  i <- which(args == flag)
  if (!length(i)) {
    return(default)
  }
  v <- args[[i + 1L]]
  args <<- args[-c(i, i + 1L)]
  v
}
substitute <- "--allow-font-substitute" %in% args
args <- setdiff(args, "--allow-font-substitute")
out <- take(
  "--out",
  file.path(dirname(dirname(here)), "figures", "fig-viewer-pages.pdf")
)
metric <- take("--metric", "visual_complete_ms")
threshold <- take("--threshold", "1000")
threshold <- if (identical(threshold, "none")) {
  NULL
} else {
  as.numeric(strsplit(threshold, ",", fixed = TRUE)[[1L]])
}
if (anyNA(threshold)) {
  stop(
    "--threshold takes milliseconds, e.g. 1000 or 100,1000, or none",
    call. = FALSE
  )
}
runs_root <- file.path(dirname(dirname(here)), "results", "pages")
if (!length(args)) {
  source(file.path(dirname(dirname(dirname(here))), "_shared", "results.R"))
  args <- current_runs("viewer_performance/pages")
  if (!length(args)) {
    message(
      "no result of contract ",
      standard_contract,
      " in ",
      runs_root,
      ": measure first"
    )
    quit(save = "no", status = 3L)
  }
}
runs <- lapply(args, read_run, runs_root = runs_root)
check_figure_runs(runs)
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
res <- plot_runs(
  runs,
  out,
  metric,
  family = figure_font(substitute),
  threshold = threshold
)
cat(sprintf(
  "written: %s and %s (%.1f x %.1f mm)\n",
  res[["pdf"]],
  res[["png"]],
  as.numeric(res[["width_mm"]]),
  as.numeric(res[["height_mm"]])
))
