# One figure of the CSV files perf.py wrote: for every dataset and measure, the rounds of each version (dots) and
# their median (bar).   Rscript topics/viewer_performance/plot.R OUT.pdf RESULTS.csv [MORE.csv ...]
# Files of different runs are drawn together; their small differences are the machine's drift, not the code's.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2L) {
  stop(
    "usage: Rscript plot.R OUT.pdf RESULTS.csv [MORE.csv ...]",
    call. = FALSE
  )
}
library(ggplot2)
rows <- do.call(
  rbind,
  lapply(args[-1L], function(f) {
    d <- read.csv(f, stringsAsFactors = FALSE)
    d$run <- tools::file_path_sans_ext(basename(f))
    d
  })
)
rows$version <- if (length(args) > 2L) {
  paste0(rows$version, "\n", rows$run)
} else {
  rows$version
}
rows$version <- factor(rows$version, levels = unique(rows$version))
rows$panel <- factor(
  paste(rows$dataset, rows$measure, sep = ": "),
  levels = unique(paste(rows$dataset, rows$measure, sep = ": "))
)
med <- aggregate(ms ~ panel + version, rows, median)
colours <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7", "#E69F00", "#56B4E9")
n_panels <- nlevels(rows$panel)
p <- ggplot(rows, aes(version, ms, colour = version)) +
  geom_errorbar(
    data = med,
    aes(ymin = ms, ymax = ms),
    width = 0.6,
    linewidth = 0.4
  ) +
  geom_jitter(width = 0.12, height = 0, size = 0.8) +
  facet_wrap(~panel, scales = "free_y", ncol = 4) +
  scale_colour_manual(
    values = rep(colours, length.out = nlevels(rows$version))
  ) +
  scale_y_continuous(limits = c(0, NA), expand = expansion(mult = c(0, 0.08))) +
  labs(x = NULL, y = "Time (ms)") +
  theme_classic(base_size = 7, base_family = "sans") +
  theme(
    legend.position = "none",
    strip.background = element_blank(),
    strip.text = element_text(size = 7, hjust = 0),
    axis.text.x = element_text(angle = 30, hjust = 1),
    axis.line = element_line(linewidth = 0.25),
    axis.ticks = element_line(linewidth = 0.25)
  )
ggsave(
  args[1L],
  p,
  width = 170,
  height = min(225, 30 + 38 * ceiling(n_panels / 4)),
  units = "mm",
  device = cairo_pdf
)
cat("wrote", args[1L], "\n")
