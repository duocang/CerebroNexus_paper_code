# The figure of viewer_performance runs: for every dataset and measure, the rounds of each revision (dots) and
# their median (bar). Usage (from the root of this repository):
#   Rscript topics/viewer_performance/scripts/plot.R [RUN_DIR ...] [--out DIR]
# Without RUN_DIR the newest run in results/ is drawn; several runs are drawn together (their small differences are
# the machine's drift, not the code's). Writes fig-viewer-performance.{pdf,png} and qa/ to DIR (default figures/).
f <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- dirname(normalizePath(sub("^--file=", "", f[[1L]]), winslash = "/"))
topic <- dirname(here)
source(file.path(dirname(topic), "_shared", "figure.R"))
args <- commandArgs(trailingOnly = TRUE)
out_i <- match("--out", args)
out <- if (is.na(out_i)) file.path(topic, "figures") else args[[out_i + 1L]]
runs <- setdiff(args, c("--out", if (!is.na(out_i)) args[[out_i + 1L]]))
if (!length(runs)) {
  all <- sort(Sys.glob(file.path(topic, "results", "*", "raw.tsv")))
  if (!length(all)) {
    stop("no run in results/", call. = FALSE)
  }
  runs <- dirname(all[[length(all)]])
}
message("runs: ", paste(basename(runs), collapse = ", "))
rows <- do.call(
  rbind,
  lapply(runs, function(d) {
    x <- utils::read.delim(file.path(d, "raw.tsv"), stringsAsFactors = FALSE)
    x$run <- basename(d)
    x[x$status == "ok", , drop = FALSE]
  })
)
rows$revision <- if (length(runs) > 1L) {
  paste0(rows$revision, "\n", rows$run)
} else {
  rows$revision
}
rows$revision <- factor(rows$revision, levels = unique(rows$revision))
rows$panel <- factor(
  paste(rows$scenario, rows$metric, sep = ": "),
  levels = unique(paste(rows$scenario, rows$metric, sep = ": "))
)
med <- stats::aggregate(value_ms ~ panel + revision, rows, stats::median)
colours <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7", "#E69F00", "#56B4E9")
ncol <- 4L
n_panels <- nlevels(rows$panel)
p <- ggplot(rows, aes(revision, value_ms, colour = revision)) +
  geom_errorbar(
    data = med,
    aes(ymin = value_ms, ymax = value_ms),
    width = 0.6,
    linewidth = 0.4
  ) +
  geom_jitter(width = 0.12, height = 0, size = 0.8) +
  facet_wrap(~panel, scales = "free_y", ncol = ncol) +
  scale_colour_manual(
    values = rep(colours, length.out = nlevels(rows$revision))
  ) +
  scale_y_continuous(limits = c(0, NA), expand = expansion(mult = c(0, 0.08))) +
  labs(x = NULL, y = "Time (ms)") +
  theme_gb() +
  theme(
    legend.position = "none",
    strip.text = element_text(size = TEXT_PT, hjust = 0),
    axis.text.x = element_text(angle = 30, hjust = 1)
  )
save_figure_to(
  out,
  "fig-viewer-performance",
  p,
  min(MAX_HEIGHT, 30 + 38 * ceiling(n_panels / ncol))
)
