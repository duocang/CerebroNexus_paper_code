# The figures of a spatial run of viewer_performance:
#   fig-viewer-spatial          one row per measure, grouped by data set; for every revision a dot at the median over
#                               the rounds and a line from the fastest to the slowest round, on a log time axis with
#                               the 1 s threshold
#   fig-viewer-spatial-scaling  time to redraw the grid when the number of sections shown changes (to 1, 4, 16, all)
#   fig-viewer-spatial-memory   peak memory of the R server and of Chrome per data set
# Usage (from the root of this repository):
#   Rscript topics/viewer_performance/scripts/spatial/plot.R [RUN_DIR ...] [--out DIR]
# Without RUN_DIR the current result set of results/spatial/ is drawn (topics/_shared/results.R: the newest run of
# the current contract, with measuring code unchanged). A RUN_DIR must be of the current contract too, and only one
# run is drawn: revisions are compared in one run (--versions A B), never across runs, whose differences would be the
# machine's drift and the harness's changes. Writes the figures {pdf,png} and qa/ to DIR (default figures/).
f <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- dirname(normalizePath(sub("^--file=", "", f[[1L]]), winslash = "/"))
topic <- dirname(dirname(here))
source(file.path(dirname(topic), "_shared", "figure.R"))
source(file.path(dirname(topic), "_shared", "results.R"))
args <- commandArgs(trailingOnly = TRUE)
out_i <- match("--out", args)
out <- if (is.na(out_i)) file.path(topic, "figures") else args[[out_i + 1L]]
runs <- setdiff(args, c("--out", if (!is.na(out_i)) args[[out_i + 1L]]))
suite <- "viewer_performance/spatial"
if (!length(runs)) {
  runs <- current_runs(suite)
  if (!length(runs)) {
    stop(
      "no result of the current contract in results/spatial/: measure first",
      call. = FALSE
    )
  }
}
if (length(runs) > 1L) {
  stop(
    "one run per figure: compare revisions within one run (--versions A B)",
    call. = FALSE
  )
}
reg <- read_registry(file.path(dirname(topic), "_shared", "harness.tsv"))
want <- reg$contract[reg$id == suite]
got <- manifest_value(runs[[1L]], "contract")
if (!identical(got, want)) {
  stop(
    basename(runs[[1L]]),
    " was measured under contract ",
    got,
    ", not the current ",
    want,
    call. = FALSE
  )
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
# the newest revision in the accent, earlier ones in greys (_shared/figure.R); revisions are in run order, oldest first
cols <- stats::setNames(
  revision_cols(nlevels(rows$revision)),
  levels(rows$revision)
)
ylim <- c(0.4, nrow(layout) + 0.6)
# The look of the three figures: no legend for one revision (what a dot and a line are goes in the caption), the
# versions only for several; no axis line on the value side and no ticks, tick labels in dark grey; the 1 s limit as
# a light dashed line named at its end; dots and lines heavy enough to carry the figure.
one_rev <- nlevels(rows$revision) == 1L
legend_theme <- theme(
  legend.position = if (one_rev) "none" else "top",
  legend.justification = "right",
  legend.title = element_blank(),
  legend.margin = margin(0, 0, 0, 0)
)
clean <- theme(
  axis.ticks = element_blank(),
  axis.text = element_text(colour = TICK_TEXT),
  plot.title = element_text(
    size = TEXT_PT,
    face = "bold",
    hjust = 0,
    margin = margin(b = 3)
  ),
  plot.title.position = "panel"
)
limit_col <- LIMIT
PT <- 1.6 # dot size
RANGE <- 0.55 # range line width
breaks_ms <- c(10, 30, 100, 300, 1000, 3000, 10000)
lab_ms <- c("10 ms", "30 ms", "100 ms", "300 ms", "1 s", "3 s", "10 s")

# the labels: bold data-set headers, indented measures
# every other data set on a light band, across the labels and the data
bands <- do.call(
  rbind,
  lapply(seq_along(sets)[c(FALSE, TRUE)], function(i) {
    yy <- layout$y[layout$scenario == sets[[i]]]
    data.frame(ymin = min(yy) - 0.5, ymax = max(yy) + 0.5)
  })
)
band_layer <- if (!is.null(bands)) {
  geom_rect(
    data = bands,
    aes(xmin = 0, xmax = Inf, ymin = ymin, ymax = ymax), # 0: the left edge on both the linear and the log axis
    fill = BAND,
    inherit.aes = FALSE
  )
}
labels <- ggplot(layout) +
  band_layer +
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
  theme(plot.margin = margin(4, 0, 1, 0, "mm"))

# group separators between the data sets
data_panel <- ggplot(summ, aes(colour = revision)) +
  band_layer +
  geom_vline(
    xintercept = 1000,
    colour = limit_col,
    linetype = "dashed",
    linewidth = LINE
  ) +
  annotate(
    "text",
    x = 1000,
    y = ylim[[2L]],
    label = "1 s",
    vjust = -0.3,
    size = TXT,
    family = FONT,
    colour = "grey30"
  ) +
  geom_linerange(
    aes(y = yy, xmin = lo, xmax = hi),
    linewidth = RANGE,
    alpha = 0.55
  ) +
  geom_point(aes(y = yy, x = med), size = PT) +
  scale_x_log10(
    breaks = breaks_ms,
    labels = lab_ms,
    expand = expansion(mult = 0.03)
  ) +
  scale_y_continuous(limits = ylim, expand = c(0, 0)) +
  scale_colour_manual(values = cols) +
  coord_cartesian(clip = "off") +
  labs(x = "Click or page load to final frame", y = NULL) +
  theme_gb() +
  theme(
    axis.text.y = element_blank(),
    axis.line.y = element_blank(),
    panel.grid.major.x = element_line(colour = "grey90", linewidth = LINE),
    plot.margin = margin(4, 1, 1, 1, "mm")
  ) +
  clean +
  legend_theme

plot <- labels + data_panel + plot_layout(widths = c(0.34, 0.66))
save_figure_to(
  out,
  "fig-viewer-spatial",
  plot,
  min(MAX_HEIGHT, 16 + 3.9 * nrow(layout))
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
      colour = limit_col,
      linetype = "dashed",
      linewidth = LINE
    ) +
    geom_linerange(
      aes(ymin = lo, ymax = hi),
      position = position_dodge(width = 0.5),
      linewidth = RANGE,
      alpha = 0.55
    ) +
    geom_point(position = position_dodge(width = 0.5), size = PT) +
    facet_grid(~dataset, scales = "free_x", space = "free_x") +
    scale_y_log10(
      breaks = c(30, 100, 300, 1000, 3000, 10000),
      labels = c("30 ms", "100 ms", "300 ms", "1 s", "3 s", "10 s")
    ) +
    scale_colour_manual(values = cols) +
    scale_x_discrete(labels = function(x) {
      sub("^(to [0-9]+|back to) ", "\\1\n", x)
    }) +
    labs(
      x = "Sections shown in the Spatial grid",
      y = NULL,
      title = "Time until the panels on screen are drawn"
    ) +
    theme_gb() +
    theme(
      axis.line.y = element_blank(),
      panel.grid.major.y = element_line(colour = "grey90", linewidth = LINE),
      strip.text = element_text(size = TEXT_PT, hjust = 0),
      panel.spacing.x = unit(6, "mm")
    ) +
    clean +
    legend_theme
  save_figure_to(out, "fig-viewer-spatial-scaling", p_sc, 68)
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
  # data sets as rows (the first on top), the two processes side by side: three values per process need no tall panel
  agg$dataset <- factor(agg$dataset, levels = rev(levels(agg$dataset)))
  p_mem <- ggplot(agg, aes(med, dataset, colour = revision)) +
    geom_linerange(
      aes(xmin = lo, xmax = hi),
      position = position_dodge(width = 0.5),
      linewidth = RANGE,
      alpha = 0.55
    ) +
    geom_point(position = position_dodge(width = 0.5), size = PT) +
    facet_wrap(~what, nrow = 1) +
    scale_colour_manual(values = cols) +
    scale_x_continuous(
      limits = c(0, NA),
      expand = expansion(mult = c(0, 0.08))
    ) +
    labs(x = "Peak resident memory (GiB)", y = NULL) +
    theme_gb() +
    theme(
      axis.line.y = element_blank(),
      panel.grid.major.x = element_line(colour = "grey90", linewidth = LINE),
      strip.text = element_text(size = TEXT_PT, face = "bold", hjust = 0),
      panel.spacing.x = unit(6, "mm")
    ) +
    clean +
    theme(axis.text.y = element_text(colour = "black")) +
    legend_theme
  save_figure_to(out, "fig-viewer-spatial-memory", p_mem, 38)
}
