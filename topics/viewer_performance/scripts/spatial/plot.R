# The figure of viewer_performance runs: one row per measure, grouped by data set; for every revision a dot at the
# median over the rounds and a line from the fastest to the slowest round, on a log time axis with the 1 s threshold.
# Usage (from the root of this repository):
#   Rscript topics/viewer_performance/scripts/spatial/plot.R [RUN_DIR ...] [--out DIR]
# Without RUN_DIR the newest run in results/ is drawn; several runs are drawn together (their small differences are
# the machine's drift, not the code's). Writes fig-viewer-spatial.{pdf,png} and qa/ to DIR (default figures/).
f <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- dirname(normalizePath(sub("^--file=", "", f[[1L]]), winslash = "/"))
topic <- dirname(dirname(here))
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
  paste0(rows$revision, " (", rows$run, ")")
} else {
  rows$revision
}
rows$revision <- factor(rows$revision, levels = unique(rows$revision))

# ---- names ---------------------------------------------------------------------------------------------
DATASETS <- c(
  `1m` = "mouse brain, 1.3 M cells",
  cosmx = "CosMx NSCLC, 800 k cells",
  allen = "Allen MERFISH, 3.9 M cells, 59 sections",
  eae = "EAE spatial"
)
MEASURES <- c(
  load = "Load data",
  overview = "Projection: first points",
  linked = "Linked views: ready",
  grid_first = "Spatial: first panel",
  grid_screen = "Spatial: panels on screen",
  enlarge = "Enlarge a panel: longest frame gap",
  restore = "Restore it: longest frame gap"
)
named <- function(x, table) unname(ifelse(x %in% names(table), table[x], x))

# ---- one row per measure, a header row per data set ------------------------------------------------------
sets <- unique(rows$scenario[order(match(rows$scenario, names(DATASETS)))])
layout <- do.call(
  rbind,
  lapply(sets, function(s) {
    m <- unique(rows$metric[rows$scenario == s])
    m <- m[order(match(m, names(MEASURES)))]
    data.frame(
      scenario = s,
      metric = c(NA, m),
      header = c(TRUE, rep(FALSE, length(m))),
      stringsAsFactors = FALSE
    )
  })
)
layout$y <- rev(seq_len(nrow(layout)))
layout$label <- ifelse(
  layout$header,
  named(layout$scenario, DATASETS),
  named(layout$metric, MEASURES)
)
rows <- merge(rows, layout[!layout$header, c("scenario", "metric", "y")])
summ <- stats::aggregate(
  value_ms ~ y + revision,
  rows,
  function(v) c(med = stats::median(v), lo = min(v), hi = max(v))
)
summ <- cbind(summ[c("y", "revision")], as.data.frame(summ$value_ms))
# the revisions of one row sit side by side, the first one on top
n_rev <- nlevels(summ$revision)
summ$yy <- summ$y + ((n_rev + 1) / 2 - as.integer(summ$revision)) * min(0.22, 0.6 / n_rev)
colours <- c("#0072B2", "#E69F00", "#009E73", "#CC79A7", "#D55E00", "#56B4E9")
cols <- stats::setNames(
  rep(colours, length.out = nlevels(rows$revision)),
  levels(rows$revision)
)
ylim <- c(0.4, nrow(layout) + 0.6)
breaks_ms <- c(10, 30, 100, 300, 1000, 3000, 10000)
lab_ms <- c("10 ms", "30 ms", "100 ms", "300 ms", "1 s", "3 s", "10 s")

# the labels: bold data-set headers, indented measures
labels <- ggplot(layout) +
  geom_text(
    aes(
      x = ifelse(header, 0, 0.04),
      y = y,
      label = label,
      fontface = ifelse(header, "bold", "plain")
    ),
    hjust = 0,
    size = TXT,
    family = FONT
  ) +
  scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
  scale_y_continuous(limits = ylim, expand = c(0, 0)) +
  theme_void() +
  theme(plot.margin = margin(0, 0, 0, 0))

# group separators between the data sets
seps <- layout$y[layout$header][-1L] + 0.5
data_panel <- ggplot(summ, aes(colour = revision)) +
  geom_hline(
    yintercept = seps,
    colour = "grey85",
    linewidth = LINE,
    linetype = "dotted"
  ) +
  geom_vline(
    xintercept = 1000,
    colour = "grey30",
    linetype = "dashed",
    linewidth = LINE
  ) +
  geom_linerange(
    aes(y = yy, xmin = lo, xmax = hi),
    linewidth = 0.35,
    alpha = 0.8
  ) +
  geom_point(aes(y = yy, x = med), size = 1.1) +
  scale_x_log10(
    breaks = breaks_ms,
    labels = lab_ms,
    expand = expansion(mult = 0.03)
  ) +
  scale_y_continuous(limits = ylim, expand = c(0, 0)) +
  scale_colour_manual(
    values = cols,
    name = "dot = median over the rounds; line = fastest to slowest round; dashed = 1 s"
  ) +
  guides(colour = guide_legend(nrow = 1, title.position = "top")) +
  labs(x = "Click (or page load) to final frame (log scale)", y = NULL) +
  theme_gb() +
  theme(
    axis.text.y = element_blank(),
    axis.ticks.y = element_blank(),
    axis.line.y = element_blank(),
    panel.grid.major.x = element_line(colour = "grey90", linewidth = LINE),
    legend.position = "top",
    legend.justification = "left",
    legend.margin = margin(0, 0, 0, 0)
  )

plot <- labels + data_panel + plot_layout(widths = c(0.34, 0.66))
save_figure_to(
  out,
  "fig-viewer-spatial",
  plot,
  min(MAX_HEIGHT, 24 + 4.4 * nrow(layout))
)
