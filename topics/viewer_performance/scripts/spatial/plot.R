# The figures of a spatial run of viewer_performance:
#   fig-viewer-spatial          one row per measure, grouped by data set; for every revision a dot at the median over
#                               the rounds and a line from the fastest to the slowest round, on a log time axis with
#                               the 1 s threshold
#   fig-viewer-spatial-scaling  time to redraw the grid when the number of sections shown changes (to 1, 4, 16, all)
#   fig-viewer-spatial-memory   peak memory of the R server and of Chrome per data set
# Usage (from the root of this repository):
#   Rscript topics/viewer_performance/scripts/spatial/plot.R [RUN_DIR ...] [--out DIR]
# Without RUN_DIR the newest run in results/ is drawn; several runs are drawn together (their small differences are
# the machine's drift, not the code's). Writes the figures {pdf,png} and qa/ to DIR (default figures/).
f <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- dirname(normalizePath(sub("^--file=", "", f[[1L]]), winslash = "/"))
topic <- dirname(dirname(here))
source(file.path(dirname(topic), "_shared", "figure.R"))
args <- commandArgs(trailingOnly = TRUE)
out_i <- match("--out", args)
out <- if (is.na(out_i)) file.path(topic, "figures") else args[[out_i + 1L]]
runs <- setdiff(args, c("--out", if (!is.na(out_i)) args[[out_i + 1L]]))
if (!length(runs)) {
  all <- sort(Sys.glob(file.path(topic, "results", "spatial", "*", "raw.tsv")))
  all <- all[!grepl("(_partial|/_)", all)]
  if (!length(all)) {
    stop("no complete spatial run in results/spatial/", call. = FALSE)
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
# runs of the first version of this suite call the value `value_ms` and have no unit: they are all times
if (!"value" %in% names(rows)) {
  rows$value <- rows$value_ms
}
if (!"unit" %in% names(rows)) {
  rows$unit <- "ms"
}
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
  restore = "Restore it: longest frame gap",
  zoom = "Zoom a panel: longest frame gap"
)
named <- function(x, table) unname(ifelse(x %in% names(table), table[x], x))

all_rows <- rows
rows <- rows[
  rows$unit == "ms" & !grepl("^grid_(n[0-9]+|all)$", rows$metric),
  ,
  drop = FALSE
]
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
  value ~ y + revision,
  rows,
  function(v) c(med = stats::median(v), lo = min(v), hi = max(v))
)
summ <- cbind(summ[c("y", "revision")], as.data.frame(summ$value))
# the revisions of one row sit side by side, the first one on top
n_rev <- nlevels(summ$revision)
summ$yy <- summ$y +
  ((n_rev + 1) / 2 - as.integer(summ$revision)) * min(0.22, 0.6 / n_rev)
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

# ---- switching the number of sections shown in the grid ----------------------------------------------------
# On the page that already drew the full grid: to 1 section, to 4, to 16, and back to all. The way back is cached, so
# it is fast: that is the point of the last step.
sc <- all_rows[grepl("^grid_(n[0-9]+|all)$", all_rows$metric), , drop = FALSE]
if (nrow(sc)) {
  total <- stats::aggregate(
    value ~ scenario,
    all_rows[all_rows$metric == "sections_total", ],
    stats::median
  )
  total <- stats::setNames(total$value, total$scenario)
  step <- function(metric, scenario) {
    ifelse(
      metric == "grid_all",
      paste0("back to all (", unname(total[scenario]), ")"),
      paste0(
        "to ",
        sub("^grid_n", "", metric),
        " section",
        ifelse(metric == "grid_n1", "", "s")
      )
    )
  }
  sc$step <- step(sc$metric, sc$scenario)
  strip_of <- function(scenario) {
    # two lines: the name, then the size and the number of sections
    nm <- sub(", [0-9.]+ sections$", "", named(scenario, DATASETS))
    paste0(sub(", ", "\n", nm), ", ", unname(total[scenario]), " sections")
  }
  sc$dataset <- factor(strip_of(sc$scenario), levels = unique(strip_of(sets)))
  order_of <- function(d) {
    n <- suppressWarnings(as.numeric(sub("^grid_n", "", d$metric)))
    n[d$metric == "grid_all"] <- Inf
    unique(d$step[order(n)])
  }
  agg <- stats::aggregate(
    value ~ dataset + revision + step,
    sc,
    function(v) c(med = stats::median(v), lo = min(v), hi = max(v))
  )
  agg <- cbind(agg[c("dataset", "revision", "step")], as.data.frame(agg$value))
  agg$step <- factor(agg$step, levels = order_of(sc))
  p_sc <- ggplot(agg, aes(step, med, colour = revision)) +
    geom_hline(
      yintercept = 1000,
      colour = "grey30",
      linetype = "dashed",
      linewidth = LINE
    ) +
    geom_linerange(
      aes(ymin = lo, ymax = hi),
      position = position_dodge(width = 0.5),
      linewidth = 0.35,
      alpha = 0.8
    ) +
    geom_point(position = position_dodge(width = 0.5), size = 1.1) +
    facet_grid(~dataset, scales = "free_x", space = "free_x") +
    scale_y_log10(
      breaks = c(30, 100, 300, 1000, 3000, 10000),
      labels = c("30 ms", "100 ms", "300 ms", "1 s", "3 s", "10 s")
    ) +
    scale_colour_manual(
      values = cols,
      name = "dot = median over the rounds; line = fastest to slowest round; dashed = 1 s"
    ) +
    guides(colour = guide_legend(nrow = 1, title.position = "top")) +
    scale_x_discrete(labels = function(x) {
      sub("^(to [0-9]+|back to) ", "\\1\n", x)
    }) +
    labs(
      x = "Sections shown in the Spatial grid",
      y = "Until the panels on screen are drawn"
    ) +
    theme_gb() +
    theme(
      legend.position = "top",
      legend.justification = "left",
      legend.margin = margin(0, 0, 0, 0),
      panel.grid.major.y = element_line(colour = "grey90", linewidth = LINE)
    )
  save_figure_to(out, "fig-viewer-spatial-scaling", p_sc, 75)
}

# ---- peak memory ------------------------------------------------------------------------------------------
mem <- all_rows[all_rows$unit == "MiB", , drop = FALSE]
if (nrow(mem)) {
  mem$what <- c(
    mem_server = "R server",
    mem_chrome = "Chrome (all its processes)"
  )[mem$metric]
  mem$dataset <- named(mem$scenario, DATASETS)
  mem$dataset <- factor(mem$dataset, levels = unique(named(sets, DATASETS)))
  agg <- stats::aggregate(
    value ~ dataset + what + revision,
    mem,
    function(v) c(med = stats::median(v), lo = min(v), hi = max(v))
  )
  agg <- cbind(
    agg[c("dataset", "what", "revision")],
    as.data.frame(agg$value / 1024)
  )
  p_mem <- ggplot(agg, aes(dataset, med, colour = revision)) +
    geom_linerange(
      aes(ymin = lo, ymax = hi),
      position = position_dodge(width = 0.5),
      linewidth = 0.35
    ) +
    geom_point(position = position_dodge(width = 0.5), size = 1.1) +
    facet_wrap(~what, nrow = 1) +
    scale_colour_manual(
      values = cols,
      name = "dot = median over the rounds; line = lowest to highest round"
    ) +
    scale_x_discrete(labels = function(x) sub(", ", "\n", x)) +
    scale_y_continuous(
      limits = c(0, NA),
      expand = expansion(mult = c(0, 0.08))
    ) +
    guides(colour = guide_legend(nrow = 1, title.position = "top")) +
    labs(x = NULL, y = "Peak resident memory (GiB)") +
    theme_gb() +
    theme(
      legend.position = "top",
      legend.justification = "left",
      legend.margin = margin(0, 0, 0, 0)
    )
  save_figure_to(out, "fig-viewer-spatial-memory", p_mem, 70)
}
