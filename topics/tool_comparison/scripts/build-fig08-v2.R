#!/usr/bin/env Rscript
# Figure 8 (v2): performance at 100,000 and 1.3 million cells, four metrics, every panel sorted best-first,
# one fixed colour per tool, showing horizontal boxplots (median + IQR) and all individual replicate points.
# Data: latest timing run in results/timing/ (default via current_runs("tool_comparison/timing")).
#   - First start (s): starts.tsv, kind == "first", t_total_s (n = 5)
#   - Restart (s): starts.tsv, kind == "again", t_total_s (n = 5)
#   - Gene query, genes 2+ (s): genes.tsv, gene_idx >= 2, t_s (n = 19)
#   - Peak memory (GiB): starts.tsv, kind == "first", server_peak_gb + browser_peak_gb (n = 5)
# Usage: Rscript build-fig08-v2.R [out-dir] [timing-run-dir]
suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
})

here <- dirname(dirname(normalizePath(
  sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[[1L]]),
  winslash = "/"
)))
source(file.path(dirname(here), "_shared", "figure.R"))
source(file.path(dirname(here), "_shared", "results.R"))

args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args) >= 1L && nzchar(args[[1L]])) args[[1L]] else file.path(here, "figures")
run <- if (length(args) >= 2L && nzchar(args[[2L]])) {
  args[[2L]]
} else {
  tryCatch(
    current_runs("tool_comparison/timing")[[1L]],
    error = function(e) {
      dirs <- sort(list.dirs(file.path(here, "results", "timing"), recursive = FALSE), decreasing = TRUE)
      if (!length(dirs)) stop("no timing run directory found", call. = FALSE)
      dirs[[1L]]
    }
  )
}

panel_header <- function(title, tag) {
  ggplot() +
    annotate("text", x = 0, y = 0.5, label = tag, hjust = 0, vjust = 0.5,
             size = 8 / .pt, fontface = "bold", family = FONT) +
    annotate("text", x = 0.032, y = 0.5, label = title, hjust = 0, vjust = 0.5,
             size = 8 / .pt, fontface = "bold", family = FONT) +
    coord_cartesian(xlim = c(0, 1), ylim = c(0, 1), expand = FALSE, clip = "off") +
    theme_void() +
    theme(plot.margin = margin(0, 0, 0, 1.5, "mm"))
}

key <- c(
  cerebronexus_h5       = "CerebroNexus (HDF5)",
  cerebronexus_embedded = "CerebroNexus (embedded)",
  vitessce              = "Vitessce",
  cellxgene             = "cellxgene",
  shinycell             = "ShinyCell",
  isee                  = "iSEE"
)
tcols <- c(
  "CerebroNexus (HDF5)"     = ACCENT,
  "CerebroNexus (embedded)" = ACCENT_LIGHT,
  "Vitessce"                = TOOL_COLS[["Vitessce"]],
  "cellxgene"               = TOOL_COLS[["cellxgene"]],
  "ShinyCell"               = TOOL_COLS[["ShinyCell"]],
  "iSEE"                    = TOOL_COLS[["iSEE"]]
)
short <- c(
  "CerebroNexus (HDF5)"     = "CerebroNexus\nHDF5",
  "CerebroNexus (embedded)" = "CerebroNexus\nemb.",
  "Vitessce"                = "Vitessce",
  "cellxgene"               = "cellxgene",
  "ShinyCell"               = "ShinyCell",
  "iSEE"                    = "iSEE"
)
metrics <- c(
  first  = "First start (s)",
  again  = "Restart (s)",
  genes2 = "Gene query, genes 2+ (s)",
  mem    = "Peak memory (GiB)"
)

st <- read.delim(file.path(run, "starts.tsv"), stringsAsFactors = FALSE)
st <- st[st$status == "ok", ]
st$tool_label <- unname(key[st$tool])
st$tot_mem <- st$server_peak_gb + st$browser_peak_gb

gn <- read.delim(file.path(run, "genes.tsv"), stringsAsFactors = FALSE)
gn <- gn[gn$status == "ok" & gn$gene_idx >= 2 & !is.na(gn$t_s), ]
gn$tool_label <- unname(key[gn$tool])

long_raw <- function(tier) {
  s1 <- st[st$tier == tier & st$kind == "first", ]
  s2 <- st[st$tier == tier & st$kind == "again", ]
  g2 <- gn[gn$tier == tier, ]
  rbind(
    data.frame(tool = s1$tool_label, metric = "first",  value = s1$t_total_s, stringsAsFactors = FALSE),
    data.frame(tool = s2$tool_label, metric = "again",  value = s2$t_total_s, stringsAsFactors = FALSE),
    data.frame(tool = g2$tool_label, metric = "genes2", value = g2$t_s,       stringsAsFactors = FALSE),
    data.frame(tool = s1$tool_label, metric = "mem",    value = s1$tot_mem,   stringsAsFactors = FALSE)
  )
}

fmtv <- function(v) ifelse(v >= 10, sprintf("%.1f", v), sprintf("%.2f", v))

panel <- function(d_raw, m, show_title = TRUE) {
  raw <- d_raw[d_raw$metric == m & !is.na(d_raw$value), ]
  med <- aggregate(value ~ tool, data = raw, FUN = median)
  mx  <- aggregate(value ~ tool, data = raw, FUN = max)
  sum_df <- merge(med, mx, by = "tool", suffixes = c("_med", "_max"))
  sum_df <- sum_df[order(sum_df$value_med), ]          # best (lowest median) first
  sum_df$rank <- rev(seq_len(nrow(sum_df)))            # best on top
  sum_df$lab <- fmtv(sum_df$value_med)
  sum_df$is_cnx <- grepl("^CerebroNexus", sum_df$tool)

  raw$rank <- sum_df$rank[match(raw$tool, sum_df$tool)]
  vmax <- max(raw$value)
  pt_size <- if (m == "genes2") 0.85 else 1.25

  ggplot() +
    geom_col(data = sum_df, aes(x = value_med, y = rank, fill = tool),
             orientation = "y", width = 0.48, alpha = 0.15) +
    geom_vline(xintercept = 0, linewidth = 0.2, colour = "grey75") +
    geom_boxplot(
      data = raw,
      aes(x = value, y = rank, group = rank, fill = tool, colour = tool),
      orientation = "y",
      width = 0.52,
      alpha = 0.28,
      linewidth = 0.35,
      outlier.shape = NA
    ) +
    geom_point(
      data = raw,
      aes(x = value, y = rank, colour = tool),
      position = position_jitter(width = 0, height = 0.14, seed = 42),
      size = pt_size,
      alpha = 0.85
    ) +
    geom_text(
      data = sum_df,
      aes(x = value_max + vmax * 0.04, y = rank, label = lab,
          fontface = ifelse(is_cnx, "bold", "plain")),
      hjust = 0, size = 6.2 / .pt, family = FONT
    ) +
    scale_fill_manual(values = tcols, guide = "none") +
    scale_colour_manual(values = tcols, guide = "none") +
    scale_x_continuous(limits = c(0, vmax * 1.36), expand = c(0, 0),
                       breaks = scales::breaks_extended(n = 4)) +
    coord_cartesian(clip = "off") +
    scale_y_continuous(
      limits = c(0.4, nrow(sum_df) + 0.6),
      breaks = sum_df$rank,
      labels = short[sum_df$tool],
      expand = c(0, 0)
    ) +
    labs(title = if (show_title) metrics[[m]] else NULL, x = NULL, y = NULL) +
    theme_void(base_family = FONT) +
    theme(
      panel.grid.major.x = element_line(colour = "grey92", linewidth = 0.2),
      axis.line.x = element_line(colour = "grey55", linewidth = 0.2),
      axis.ticks.x = element_line(colour = "grey55", linewidth = 0.2),
      axis.ticks.length.x = unit(0.7, "mm"),
      axis.text.x = element_text(size = 5.5, colour = "grey30", margin = margin(t = 2)),
      plot.title = element_text(size = 7, face = "bold", hjust = 0.5, margin = margin(b = 1.5)),
      axis.text.y = element_text(
        size = 6.2, hjust = 1, lineheight = 0.9, margin = margin(r = 1.5),
        face = ifelse(grepl("^CerebroNexus", sum_df$tool), "bold", "plain")
      ),
      plot.margin = margin(1, 3, 1, 1.5, "mm")
    )
}

d1 <- long_raw(100000)
d2 <- long_raw(1300000)
r1 <- wrap_plots(lapply(names(metrics), function(m) panel(d1, m)), nrow = 1)
r2 <- wrap_plots(lapply(names(metrics), function(m) panel(d2, m)), nrow = 1)
fig <- wrap_plots(
  wrap_elements(full = panel_header("100,000 cells", "a")), r1,
  wrap_elements(full = panel_header("1.3 million cells", "b")), r2,
  ncol = 1,
  heights = unit(c(5, 6, 5, 3), c("mm", "null", "mm", "null"))
)
fig <- fig + plot_annotation(theme = theme(plot.margin = margin(2, 3, 3, 3, "mm")))
save_figure_to(out_dir, "fig-tool-timing", fig, height = 107, width = WIDTH)
