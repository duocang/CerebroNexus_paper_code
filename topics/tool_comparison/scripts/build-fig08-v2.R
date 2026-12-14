#!/usr/bin/env Rscript
# Figure 8 (v2): performance at 100,000 and 1.3 million cells, four metrics, every panel sorted best-first,
# one fixed colour per tool. Data: results/timing/20261201-134349_8.5.10_40e939f (summary.md medians;
# peak memory = median over first starts of server + browser peak resident memory, from starts.tsv).
# Usage: build-fig08-v2.R [out-dir]
source("/Users/nuioi/projects/2026_07_01_cerebreNexus/CerebroNexus_paper_code/topics/_shared/figure.R")
suppressPackageStartupMessages({ library(ggplot2); library(patchwork) })
source("/Users/nuioi/projects/2026_07_01_cerebreNexus/draft/manuscript/figures/source/_shared/panel_head.R")
args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args)) args[[1]] else "/private/tmp/claude-501/s/431917043841/scratchpad/fig08_v2"
run <- "/Users/nuioi/projects/2026_07_01_cerebreNexus/CerebroNexus_paper_code/topics/tool_comparison/results/timing/20261201-134349_8.5.10_40e939f"

sm <- readLines(file.path(run, "summary.md"))
sm <- sm[grepl("^\\| [0-9,]+ \\|", sm)]
tab <- do.call(rbind, lapply(strsplit(sm, "\\|"), function(x) trimws(x[2:13])))
tab <- data.frame(tab, stringsAsFactors = FALSE)
names(tab) <- c("cells", "tool", "build", "artifact", "first", "again", "server", "browser", "gene1", "genes2", "okS", "okG")
tab$cells <- as.numeric(gsub(",", "", tab$cells))
num <- function(x) suppressWarnings(as.numeric(x))
st <- read.delim(file.path(run, "starts.tsv"))
st <- st[st$status == "ok" & st$kind == "first", ]
st$tot <- st$server_peak_gb + st$browser_peak_gb
pk <- aggregate(tot ~ tier + tool, data = st, FUN = median)
key <- c(cerebronexus_h5 = "CerebroNexus (HDF5)", cerebronexus_embedded = "CerebroNexus (embedded)",
         vitessce = "Vitessce", cellxgene = "cellxgene", shinycell = "ShinyCell", isee = "iSEE")
pk$tool <- key[pk$tool]

tcols <- c("CerebroNexus (HDF5)" = ACCENT, "CerebroNexus (embedded)" = ACCENT_LIGHT,
           "Vitessce" = TOOL_COLS[["Vitessce"]], "cellxgene" = TOOL_COLS[["cellxgene"]],
           "ShinyCell" = TOOL_COLS[["ShinyCell"]], "iSEE" = TOOL_COLS[["iSEE"]])
metrics <- c(first = "First start (s)", again = "Restart (s)", genes2 = "Gene query, genes 2+ (s)", mem = "Peak memory (GiB)")

long <- function(tier) {
  t <- tab[tab$cells == tier, ]
  rows <- lapply(names(metrics), function(m) {
    v <- if (m == "mem") pk$tot[match(paste(as.integer(tier), t$tool), paste(as.integer(pk$tier), pk$tool))] else num(t[[m]])
    data.frame(tool = t$tool, metric = m, value = v, stringsAsFactors = FALSE)
  })
  d <- do.call(rbind, rows); d[!is.na(d$value), ]
}
short <- c("CerebroNexus (HDF5)" = "CerebroNexus\nHDF5", "CerebroNexus (embedded)" = "CerebroNexus\nemb.",
           Vitessce = "Vitessce", cellxgene = "cellxgene", ShinyCell = "ShinyCell", iSEE = "iSEE")
fmtv <- function(v) ifelse(v >= 10, sprintf("%.1f", v), sprintf("%.2f", v))
panel <- function(d, m, title = NULL, show_title = TRUE) {
  x <- d[d$metric == m, ]
  x <- x[order(x$value), ]                       # best (lowest) first
  x$rank <- rev(seq_len(nrow(x)))                 # best on top
  vmax <- max(x$value)
  x$lab <- fmtv(x$value)
  x$is_cnx <- grepl("^CerebroNexus", x$tool)
  ggplot(x) +
    geom_col(aes(x = value, y = rank, fill = tool), width = 0.72, orientation = "y") +
    geom_text(aes(x = value + vmax * 0.03, y = rank, label = lab, fontface = ifelse(is_cnx, "bold", "plain")),
              hjust = 0, size = 6.2 / .pt, family = FONT) +
    scale_fill_manual(values = tcols, guide = "none") +
    scale_x_continuous(limits = c(0, vmax * 1.42), expand = c(0, 0)) +
    coord_cartesian(clip = "off") +
    scale_y_continuous(limits = c(0.4, nrow(x) + 0.6), breaks = x$rank, labels = short[x$tool], expand = c(0, 0)) +
    labs(title = if (show_title) metrics[[m]] else NULL, x = NULL, y = NULL) +
    theme_void(base_family = FONT) +
    theme(plot.title = element_text(size = 7, face = "bold", hjust = 0.5, margin = margin(b = 1.5)),
          axis.text.y = element_text(size = 6.2, hjust = 1, lineheight = 0.9, margin = margin(r = 1.5),
                                     face = ifelse(grepl("^CerebroNexus", x$tool), "bold", "plain")),
          plot.margin = margin(1, 3, 1, 1.5, "mm"))
}
d1 <- long(100000); d2 <- long(1300000)
r1 <- wrap_plots(lapply(names(metrics), function(m) panel(d1, m)), nrow = 1)
r2 <- wrap_plots(lapply(names(metrics), function(m) panel(d2, m)), nrow = 1)
fig <- wrap_plots(panel_header("100,000 cells", "a"), r1, panel_header("1.3 million cells", "b"), r2,
                  ncol = 1, heights = unit(c(5, 1, 5, 1), c("mm", "null", "mm", "null")))
fig <- fig + plot_layout(heights = c(0.07, 6.9, 0.07, 3.6))
save_figure_to(out_dir, "fig-tool-timing", fig, height = 100, width = WIDTH)
