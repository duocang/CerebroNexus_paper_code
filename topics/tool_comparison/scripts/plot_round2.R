# The round-2 figures of the tool comparison, redrawn from the result tables of its tasks:
#   fig-tool-comparison          capability matrix (Task 1), selection accuracy (Task 2), cost at three sizes (Task 3)
#   fig-tool-comparison-start    ready and first-plot time per size, and the spread of every single start
#   fig-tool-comparison-memory   server and browser memory
#   fig-tool-comparison-task4    build and deploy times, login / data / restore / killed-update matrix (Task 4)
# Usage (from the repository root):
#   Rscript topics/tool_comparison/scripts/plot_round2.R [--results DIR] [--out DIR]
# --results: the folder with task1_summary.csv, task2_summary.csv, summary_task3.csv, task3/, task4/
# (default archive/round2/results, the tables of the round-2 measurements on CerebroNexus 6.0.0; a new run of
# scripts/tasks/ and scripts/report/ write the same tables to results/: --results results); --out: default figures/.
f <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- dirname(normalizePath(sub("^--file=", "", f[[1L]]), winslash = "/"))
topic <- dirname(here)
args <- commandArgs(trailingOnly = TRUE)
take <- function(flag, default) {
  i <- match(flag, args)
  if (is.na(i)) default else args[[i + 1L]]
}
res <- take("--results", file.path(topic, "archive", "round2", "results"))
out <- take("--out", file.path(topic, "figures"))
suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
})
source(file.path(here, "round2_figures.R"))
dir.create(out, recursive = TRUE, showWarnings = FALSE)
p <- function(...) file.path(res, ...)
done <- plot_tool_comparison(
  p("task1_summary.csv"),
  p("task2_summary.csv"),
  p("summary_task3.csv"),
  out
)
done <- c(done, plot_start_figure(p("task3", "task3_starts.csv"), out))
done <- c(done, plot_memory_figure(p("summary_task3.csv"), out))
t4 <- p("task4", c("task4_build.csv", "task4_deploy.csv", "task4_state.csv", "task4_update.csv"))
if (all(file.exists(t4))) {
  done <- c(done, plot_task4_figure(t4[[1]], t4[[2]], t4[[3]], t4[[4]], out))
}
message("wrote ", paste(basename(unlist(done)), collapse = ", "))
