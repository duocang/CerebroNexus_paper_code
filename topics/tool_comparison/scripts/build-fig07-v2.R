#!/usr/bin/env Rscript
# Modern Nature Methods / scIB / funkyheatmap redesigns for Figure 7 & Figure 8
# using 100% exact v8.5.10 CerebroNexus_paper_code measurements,
# strictly compliant with topics/_shared/figure.R and check_figures.R.

source("/Users/nuioi/projects/2026_07_01_cerebreNexus/CerebroNexus_paper_code/topics/_shared/figure.R")
suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
  library(scales)
})

args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args)) args[[1]] else "/private/tmp/claude-501/s/431917043841/scratchpad/fig07_v2"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

TXT6  <- 6.0 / .pt
TXT65 <- 6.5 / .pt
TXT7  <- 7.0 / .pt

# ==============================================================================
# FIGURE 7 REDESIGN: funkyheatmap-style Capability + Proportional Jaccard Bars
# ==============================================================================
cap_dir <- "/Users/nuioi/projects/2026_07_01_cerebreNexus/CerebroNexus_paper_code/topics/tool_comparison/results/capability/20261201-205949_8.5.10_40e939f"
t1 <- read.csv(file.path(cap_dir, "task1_summary.csv"), stringsAsFactors = FALSE, check.names = FALSE)
t2 <- read.csv(file.path(cap_dir, "task2_summary.csv"), stringsAsFactors = FALSE, check.names = FALSE)

ord <- c("CerebroNexus", "ShinyCell", "iSEE", "cellxgene", "Vitessce")
feats <- c("Import", "Embeddings", "Clusters", "TCR view", "TCR column", "Spatial", "Tissue image", "Duplicate names")
fmt_num <- function(x) format(x, scientific = FALSE, drop0trailing = TRUE)
# Map task1_summary to grades (exact same logic as plot.R)
worst <- function(x) {
  x <- x[!is.na(x) & nzchar(x) & x != "n/a"]
  for (g in c("error", "absent", "manual")) if (g %in% x) return(g)
  "auto"
}
cap_rows <- do.call(rbind, lapply(ord, function(tl) {
  sub <- t1[t1$tool == tl, ]
  main <- sub[sub$dataset != "I4", ]
  i4 <- sub[sub$dataset == "I4", ]
  imp_grade <- if (any(tolower(as.character(main$default_route_failed)) == "true" |
                       tolower(as.character(main$workaround_applied)) == "true", na.rm = TRUE)) "manual" else "auto"
  dup_grade <- as.character(i4$i4_behaviour[1])
  data.frame(
    tool = tl,
    feature = feats,
    grade = c(
      imp_grade,
      worst(main$grade_embedding),
      worst(main$grade_clustering),
      worst(main$grade_tcr_clonotype_view),
      worst(main$grade_tcr_column),
      worst(main$grade_spatial_coordinates),
      worst(main$grade_tissue_image),
      dup_grade
    ),
    stringsAsFactors = FALSE
  )
}))
cap_rows$y <- length(ord) + 1 - match(cap_rows$tool, ord)


# Cell-identifier export (Task 2, attribute route): exact for both truth sets by the default route = pass;
# exact where offered but one set needs extra configuration = manual; export ignores the selection = unfiltered;
# no export route = absent
id_grade <- vapply(ord, function(tl) {
  a <- t2[t2$tool == tl & grepl("^attribute", t2$route), ]
  if (!nrow(a) || all(a$result == "no export route")) return("absent")
  j <- suppressWarnings(as.numeric(a$jaccard_median))
  if (all(a$result == "ok") && all(j == 1)) return("auto")
  if (any(a$result == "ok" & j == 1)) return("manual")
  "unfiltered"
}, "")
idc <- data.frame(tool = ord, y = length(ord):1, grade = id_grade, x = 9.4)
print(idc)
# Panel a: Clean funkyheatmap capability matrix
feat7 <- feats[1:7]
c7 <- cap_rows[cap_rows$feature %in% feat7, ]
c7$x <- match(c7$feature, feat7)
dup <- cap_rows[cap_rows$feature == "Duplicate names", ]
dup$x <- 8.3

score <- data.frame(
  tool = ord,
  y = length(ord):1,
  n = vapply(ord, function(tl) {
    sum(c7$grade[c7$tool == tl] == "auto") +
      sum(dup$grade[dup$tool == tl] == "rejected") +
      sum(idc$grade[idc$tool == tl] == "auto")
  }, 0)
)
row_bg <- data.frame(
  ymin = (5:1) - 0.44,
  ymax = (5:1) + 0.44,
  fill = c("#FFF5EE", "#F6F8FA", "#FFFFFF", "#F6F8FA", "#FFFFFF")
)

p7a <- ggplot() +
  geom_rect(data = row_bg, aes(xmin = 0.4, xmax = 12.5, ymin = ymin, ymax = ymax, fill = I(fill))) +
  # Auto: crisp filled emerald circle
  geom_point(data = c7[c7$grade == "auto", ], aes(x, y),
             shape = 21, size = 4.6, fill = STATUS[["pass"]], colour = "white", stroke = 0.4) +
  # Manual: amber half/ring badge (filled amber inner dot + outer ring)
  geom_point(data = c7[c7$grade == "manual", ], aes(x, y),
             shape = 21, size = 4.6, fill = "#FEF3C7", colour = STATUS[["manual"]], stroke = 0.85) +
  geom_point(data = c7[c7$grade == "manual", ], aes(x, y),
             shape = 16, size = 1.9, colour = STATUS[["manual"]]) +
  # Absent: subtle hollow circle
  geom_point(data = c7[c7$grade == "absent", ], aes(x, y),
             shape = 21, size = 4.2, fill = "white", colour = "#CBD5E1", stroke = 0.55) +
  # Duplicate names guard
  geom_point(data = dup[dup$grade == "rejected", ], aes(x, y),
             shape = 23, size = 3.2, fill = STATUS[["refused"]], colour = "white", stroke = 0.4) +
  geom_point(data = dup[dup$grade == "silent", ], aes(x, y),
             shape = 25, size = 3.0, fill = STATUS[["fail"]], colour = "white", stroke = 0.4) +
  # Cell-identifier export
  geom_point(data = idc[idc$grade == "auto", ], aes(x, y), shape = 21, size = 4.6, fill = STATUS[["pass"]], colour = "white", stroke = 0.4) +
  geom_point(data = idc[idc$grade == "manual", ], aes(x, y), shape = 21, size = 4.6, fill = "#FEF3C7", colour = STATUS[["manual"]], stroke = 0.85) +
  geom_point(data = idc[idc$grade == "manual", ], aes(x, y), shape = 16, size = 1.9, colour = STATUS[["manual"]]) +
  geom_point(data = idc[idc$grade == "absent", ], aes(x, y), shape = 21, size = 4.2, fill = "white", colour = "#CBD5E1", stroke = 0.55) +
  geom_point(data = idc[idc$grade == "unfiltered", ], aes(x, y), shape = 4, size = 3.0, colour = STATUS[["fail"]], stroke = 1.1) +
  # Score progress bar (funkyheatmap track)
  geom_segment(data = score, aes(x = 10.2, xend = 11.8, y = y, yend = y),
               linewidth = 3.2, colour = "#E5E7EB", lineend = "butt") +
  geom_segment(data = score, aes(x = 10.2, xend = 10.2 + (n / 9) * 1.6, y = y, yend = y),
               linewidth = 3.2, colour = STATUS[["pass"]], lineend = "butt") +
  geom_text(data = score, aes(x = 11.95, y = y, label = paste0(n, "/9"),
                              fontface = ifelse(n == max(n), "bold", "plain")),
            hjust = 0, size = TXT65, family = FONT) +
  annotate("text", x = 11.0, y = 5.65, label = "Default\nscore", size = TXT6, family = FONT,
           fontface = "bold", lineheight = 0.9, vjust = 0) +
  scale_x_continuous(
    breaks = c(1:7, 8.3, 9.4),
    labels = c("Import", "Embed-\ndings", "Clusters", "TCR\nview", "TCR\ncolumn", "Spatial", "Tissue\nimage", "Dup.\nnames", "Cell-ID\nexport"),
    limits = c(0.4, 12.55), expand = c(0, 0)
  ) +
  scale_y_continuous(
    breaks = 5:1,
    labels = parse(text = ifelse(ord == "CerebroNexus", "bold('CerebroNexus')", paste0("'", ord, "'"))),
    limits = c(0.45, 6.15), expand = c(0, 0)
  ) +
  labs(title = NULL, x = NULL, y = NULL) +
  theme_gb() +
  theme(
    plot.title = element_text(size = TEXT_PT, face = "bold", hjust = 0, margin = margin(b = 2, l = 10)),
    axis.line = element_blank(),
    axis.ticks = element_blank(),
    axis.text.x = element_text(size = 6.2, lineheight = 0.9, margin = margin(t = 2)),
    axis.text.y = element_text(size = 7.0, hjust = 1, margin = margin(r = 3)),
    plot.margin = margin(2, 2, 1, 2, "mm")
  )


p7_leg <- ggplot() +
  geom_point(aes(x = 0.5, y = 0.5), shape = 21, size = 3.2, fill = STATUS[["pass"]], colour = "white", stroke = 0.35) +
  annotate("text", x = 0.85, y = 0.5, label = "Default call", hjust = 0, size = TXT6, family = FONT) +
  geom_point(aes(x = 2.55, y = 0.5), shape = 21, size = 3.2, fill = "#FEF3C7", colour = STATUS[["manual"]], stroke = 0.7) +
  geom_point(aes(x = 2.55, y = 0.5), shape = 16, size = 1.4, colour = STATUS[["manual"]]) +
  annotate("text", x = 2.9, y = 0.5, label = "Extra step / code", hjust = 0, size = TXT6, family = FONT) +
  geom_point(aes(x = 5.05, y = 0.5), shape = 21, size = 3.0, fill = "white", colour = "#CBD5E1", stroke = 0.5) +
  annotate("text", x = 5.4, y = 0.5, label = "Not offered", hjust = 0, size = TXT6, family = FONT) +
  geom_point(aes(x = 7.0, y = 0.5), shape = 23, size = 2.6, fill = STATUS[["refused"]], colour = "white", stroke = 0.35) +
  annotate("text", x = 7.3, y = 0.5, label = "Duplicates refused", hjust = 0, size = TXT6, family = FONT) +
  geom_point(aes(x = 9.55, y = 0.5), shape = 25, size = 2.4, fill = STATUS[["fail"]], colour = "white", stroke = 0.35) +
  annotate("text", x = 9.85, y = 0.5, label = "Kept silently", hjust = 0, size = TXT6, family = FONT) +
  geom_point(aes(x = 11.6, y = 0.5), shape = 4, size = 2.4, colour = STATUS[["fail"]], stroke = 1.0) +
  annotate("text", x = 11.9, y = 0.5, label = "Exports all cells", hjust = 0, size = TXT6, family = FONT) +
  coord_cartesian(xlim = c(0.2, 14.2), ylim = c(0, 1)) +
  theme_void() +
  theme(plot.margin = margin(0, 2, 1, 2, "mm"))

fig7 <- p7a / p7_leg + plot_layout(heights = c(1.0, 0.12))
save_figure_to(out_dir, "fig-tool-capability", fig7, height = 62, width = WIDTH)
