# Draw figures/fig-tcell-clone-tracking.{pdf,png} to the Genome Biology rules
# used in topics/interface_figures (170 mm wide, Arial, 7 pt text, 8 pt bold
# panel labels, lines >= 0.25 pt, colour-blind-safe colours, legends inside).
#
#   Rscript scripts/figures.R <inputs-dir> <data-dir> <captures-dir> <out-dir>
#
# <inputs-dir>/tcell.rds is written by prepare_inputs.R from the CRB the Viewer
# shows (original harmony_umap coordinates and trajectory values); the small
# tables come from <data-dir>. The Linked views status row is an unmodified
# crop of the Viewer capture; every scatter is redrawn from the coordinates.

suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
})

WIDTH <- 170
MAX_HEIGHT <- 225
FONT <- "Arial"
TEXT_PT <- 7
TAG_PT <- 8
MIN_PT <- 6
LINE <- 0.5 / .pt
TXT <- TEXT_PT / .pt
OTHER <- "#C5C8CB"
SITES <- c(T = "#D55E00", N = "#009E73", P = "#0072B2")
SITE_LABELS <- c(T = "Tumour (T)", N = "Adjacent normal (N)", P = "Blood (P)")
# Cell states named in the meta-cluster labels (CD8.c06.Tem.GZMK -> Tem); 41
# meta-clusters cannot be told apart by colour, so panel a colours their state,
# with Paul Tol's colour-blind-safe "muted" set plus black and grey.
STATES <- c(
  Tn = "#88CCEE",
  Tm = "#332288",
  Tem = "#44AA99",
  Temra = "#DDCC77",
  Trm = "#999933",
  Tex = "#CC6677",
  `Tk/MAIT` = "#AA4499",
  ISG = "#000000",
  Treg = "#882255",
  `Tfh/Th17` = "#117733",
  Mix = "#999999"
)

theme_gb <- function() {
  theme_classic(base_size = TEXT_PT, base_family = FONT) +
    theme(
      text = element_text(size = TEXT_PT, colour = "black"),
      axis.text = element_text(size = TEXT_PT, colour = "black"),
      axis.title = element_text(size = TEXT_PT),
      legend.text = element_text(size = TEXT_PT),
      legend.title = element_text(size = TEXT_PT),
      strip.text = element_text(size = TEXT_PT),
      strip.background = element_blank(),
      axis.line = element_line(linewidth = LINE),
      axis.ticks = element_line(linewidth = LINE),
      axis.ticks.length = unit(1, "mm"),
      legend.key.size = unit(3, "mm"),
      legend.background = element_blank(),
      plot.margin = margin(1, 1, 1, 1, "mm"),
      plot.tag = element_text(size = TAG_PT, face = "bold", family = FONT),
      plot.tag.position = c(0, 1),
      plot.tag.location = "plot"
    )
}
theme_embedding <- function() {
  theme_gb() + theme(axis.text = element_blank(), axis.ticks = element_blank())
}
# Point clouds are the only raster parts of the PDF, at 300 dpi.
raster_points <- function(...) ggrastr::rasterise(geom_point(...), dpi = 300)

state_of <- function(meta_cluster) {
  state <- sub("^CD[48]\\.c[0-9]+\\.([^.]+)\\..*$", "\\1", meta_cluster)
  state[state %in% c("Tk", "MAIT")] <- "Tk/MAIT"
  state[state %in% c("Tfh", "TfhTh1", "Th17")] <- "Tfh/Th17"
  factor(state, levels = names(STATES))
}

# --- screenshot crops (as topics/interface_figures/scripts/figures.R) --------

draw_tcell_figure <- function(inputs, data_dir, captures, out) {
  dir.create(file.path(out, "qa"), recursive = TRUE, showWarnings = FALSE)
  QA <- list()
  capture_record <- function(name) {
    jsonlite::read_json(
      file.path(captures, paste0(name, ".json")),
      simplifyVector = TRUE
    )
  }
  shot <- function(panel, name, rect, width_mm) {
    record <- capture_record(name)
    dpr <- record$viewport$dpr
    img <- png::readPNG(file.path(captures, paste0(name, ".png")))
    px <- round(rect * dpr)
    stopifnot(
      px[1] >= 0,
      px[2] >= 0,
      px[1] + px[3] <= ncol(img),
      px[2] + px[4] <= nrow(img)
    )
    crop <- img[(px[2] + 1):(px[2] + px[4]), (px[1] + 1):(px[1] + px[3]), 1:3]
    scale <- width_mm / rect[3]
    t <- record$text
    inside <- t$x >= rect[1] - 1 &
      t$y >= rect[2] - 1 &
      t$x + t$w <= rect[1] + rect[3] + 1 &
      t$y + t$h <= rect[2] + rect[4] + 1
    cut <- !inside &
      t$x < rect[1] + rect[3] &
      t$x + t$w > rect[1] &
      t$y < rect[2] + rect[4] &
      t$y + t$h > rect[2]
    small <- inside & t$px * scale * .pt < MIN_PT
    QA[[length(QA) + 1L]] <<- data.frame(
      figure = "fig-tcell-clone-tracking",
      panel = panel,
      capture = name,
      crop_css = paste(round(rect), collapse = " "),
      width_mm = round(width_mm, 1),
      height_mm = round(rect[4] * scale, 1),
      ppi = round(px[3] / (width_mm / 25.4)),
      min_text_pt = round(
        if (any(inside)) min(t$px[inside]) * scale * .pt else NA_real_,
        2
      ),
      below_6pt = paste(unique(t$text[small]), collapse = " | "),
      cut_text = paste(unique(t$text[cut]), collapse = " | ")
    )
    ggplot() +
      annotation_raster(crop, 0, px[3], -px[4], 0, interpolate = FALSE) +
      coord_fixed(xlim = c(0, px[3]), ylim = c(-px[4], 0), expand = FALSE) +
      theme_void(base_family = FONT) +
      theme(plot.margin = margin(0, 0, 0, 0))
  }
  # The Linked views status row: count, composition chip, origin and the
  # per-view coverage chips, up to (not including) Focus / Clear.
  status_row <- function(name) {
    t <- capture_record(name)$text
    anchor <- t[grepl("selected$", t$text), , drop = FALSE][1, ]
    row <- t[
      abs(t$y - anchor$y) < 6 & t$x > 250 & !t$text %in% c("Focus", "Clear"),
      ,
      drop = FALSE
    ]
    x0 <- min(row$x) - 12
    x1 <- max(row$x + row$w) + 16
    c(x0, anchor$y - 12, x1 - x0, anchor$h + 24)
  }

  tc <- readRDS(file.path(inputs, "tcell.rds"))
  d <- tc$cells
  selected <- utils::read.csv(
    file.path(data_dir, "selected_clones.csv"),
    stringsAsFactors = FALSE
  )
  sharing <- utils::read.csv(
    file.path(data_dir, "sharing_summary.csv"),
    stringsAsFactors = FALSE
  )
  pt <- utils::read.csv(
    file.path(data_dir, "pseudotime_primary.csv"),
    stringsAsFactors = FALSE,
    colClasses = c(site = "character")
  )
  primary <- selected[selected$role == "primary", ]
  control <- selected[selected$role == "control", ]

  # a: all 397,810 cells on the computed harmony_umap, coloured by state.
  d$state <- state_of(d$meta_cluster)
  set.seed(1)
  bg <- d[sample.int(nrow(d)), ]
  a <- ggplot(bg, aes(x, y)) +
    raster_points(
      aes(colour = state),
      size = 0.02,
      stroke = 0,
      show.legend = TRUE
    ) +
    scale_colour_manual(
      values = STATES,
      name = "State in meta-cluster",
      drop = FALSE
    ) +
    guides(colour = guide_legend(override.aes = list(size = 1.6), ncol = 1)) +
    labs(x = "harmony_umap 1", y = "harmony_umap 2", tag = "a") +
    theme_embedding() +
    theme(legend.position = "right", legend.key.size = unit(2.6, "mm"))

  # c: the primary clone by site over the grey atlas.
  clone <- d[d$role %in% "primary", ]
  clone$site <- factor(clone$site, levels = names(SITES))
  c_plot <- ggplot(d, aes(x, y)) +
    raster_points(colour = OTHER, size = 0.02, stroke = 0) +
    geom_point(
      data = clone,
      aes(fill = site),
      shape = 21,
      size = 1.6,
      stroke = 2 * LINE,
      colour = "black"
    ) +
    scale_fill_manual(
      values = SITES,
      labels = SITE_LABELS,
      name = NULL,
      drop = FALSE
    ) +
    labs(x = "harmony_umap 1", y = "harmony_umap 2", tag = "c") +
    theme_embedding() +
    theme(legend.position = c(0.02, 0.98), legend.justification = c(0, 1))

  # b: the patient's CD8 clones by the sites they are seen at.
  patterns <- c("T", "N", "P", "T+N", "T+P", "N+P", "T+N+P")
  sh <- sharing[sharing$lineage == "CD8" & sharing$sites %in% patterns, ]
  sh <- merge(data.frame(sites = patterns), sh, all.x = TRUE)
  sh$clones[is.na(sh$clones)] <- 0L
  sh$sites <- factor(sh$sites, levels = patterns)
  sh$kind <- ifelse(
    grepl("+", as.character(sh$sites), fixed = TRUE),
    "shared",
    "private"
  )
  b <- ggplot(sh, aes(sites, clones, fill = kind)) +
    geom_col(width = 0.7) +
    geom_text(aes(label = clones), vjust = -0.4, size = TXT, family = FONT) +
    scale_fill_manual(
      values = c(private = "#999999", shared = "#0072B2"),
      name = NULL
    ) +
    scale_y_continuous(expand = expansion(mult = c(0, 0.15))) +
    labs(x = "Sites the clone is seen at", y = "CD8 clones (CTaa)", tag = "b") +
    theme_gb() +
    theme(
      legend.position = c(0.98, 0.98),
      legend.justification = c(1, 1),
      axis.text.x = element_text(angle = 45, hjust = 1)
    )

  # d: published pseudotime (rank-scaled, as the Viewer shows it) of every
  # cell of the primary clone, by site, under the spread of all cells of each
  # meta-cluster on the continuum (box: quartiles; whiskers: 1.5 IQR).
  short <- function(x) sub("^CD8\\.c[0-9]+\\.", "", x)
  on_path <- d[!is.na(d$pseudotime), c("meta_cluster", "pseudotime")]
  on_path$row <- paste("All CD8,", short(on_path$meta_cluster))
  order_rows <- names(sort(tapply(
    on_path$pseudotime,
    on_path$row,
    stats::median
  )))
  site_rows <- c(P = "Clone in P", N = "Clone in N", T = "Clone in T")
  rows <- c(site_rows, rev(order_rows))
  on_path$row <- factor(on_path$row, levels = rows)
  pt$row <- factor(site_rows[pt$site], levels = rows)
  pt$state <- short(pt$meta_cluster)
  shown <- pt[!is.na(pt$pseudotime), ]
  off <- pt[is.na(pt$pseudotime), ]
  shapes <- c(
    Tn.MAL = 21,
    Tm.IL7R = 22,
    Tem.CXCR5 = 24,
    Tem.GZMK = 23,
    Trm.ZNF683 = 25
  )
  shown$state <- factor(
    shown$state,
    levels = intersect(names(shapes), unique(shown$state))
  )
  set.seed(2)
  d_plot <- ggplot(shown, aes(pseudotime, row)) +
    geom_boxplot(
      data = on_path,
      outliers = FALSE,
      width = 0.55,
      linewidth = LINE,
      fill = "grey92",
      colour = "grey40"
    ) +
    geom_hline(
      yintercept = 3.5,
      linewidth = LINE,
      colour = "grey70",
      linetype = "dashed"
    ) +
    geom_point(
      aes(fill = site, shape = state),
      size = 1.6,
      stroke = 2 * LINE,
      colour = "black",
      position = position_jitter(width = 0, height = 0.2)
    ) +
    scale_fill_manual(values = SITES, guide = "none") +
    scale_shape_manual(values = shapes[levels(shown$state)], name = NULL) +
    scale_x_continuous(
      limits = c(0, 1),
      breaks = seq(0, 1, 0.25),
      expand = expansion(mult = 0.01)
    ) +
    scale_y_discrete(drop = FALSE) +
    labs(
      x = "CD8 pseudotime (rank-scaled, as in the Viewer)",
      y = NULL,
      tag = "d",
      caption = if (nrow(off)) {
        sprintf(
          "Off the continuum: %s",
          paste(sprintf("%s (%s)", off$state, off$site), collapse = ", ")
        )
      }
    ) +
    theme_gb() +
    theme(
      legend.position = "bottom",
      legend.margin = margin(0, 0, 0, 0),
      plot.caption = element_text(size = TEXT_PT, hjust = 0),
      plot.caption.position = "plot"
    )

  # e: cells per site of both clones; the control has none in N or P.
  cov <- rbind(
    data.frame(
      clone = "Primary",
      site = c("T", "N", "P"),
      cells = unlist(primary[c("T", "N", "P")])
    ),
    data.frame(
      clone = "Control",
      site = c("T", "N", "P"),
      cells = unlist(control[c("T", "N", "P")])
    )
  )
  cov$clone <- factor(cov$clone, levels = c("Primary", "Control"))
  cov$site <- factor(cov$site, levels = names(SITES))
  e <- ggplot(cov, aes(site, cells, fill = site)) +
    geom_col(width = 0.7) +
    geom_text(aes(label = cells), vjust = -0.4, size = TXT, family = FONT) +
    facet_wrap(~clone, nrow = 1) +
    scale_fill_manual(values = SITES, guide = "none") +
    scale_y_continuous(expand = expansion(mult = c(0, 0.15))) +
    labs(x = "Site", y = "CD8 cells of the clone", tag = "e") +
    theme_gb()

  rect <- status_row("tcell-linked-primary")
  strip_w <- 150 # its smallest interface text prints at >= 6 pt
  strip <- shot("status", "tcell-linked-primary", rect, strip_w)
  strip_h <- rect[4] * strip_w / rect[3]

  top <- a + c_plot + plot_layout(widths = c(1.25, 1))
  # The screenshot gets an absolute size (relative sizes would shrink it with
  # the other rows' axes and legends, and its interface text below 6 pt).
  middle <- plot_spacer() +
    strip +
    plot_spacer() +
    plot_layout(widths = unit(c(1, strip_w, 1), c("null", "mm", "null")))
  bottom <- b + d_plot + e + plot_layout(widths = c(0.75, 1.6, 0.85))
  plot <- top /
    middle /
    bottom +
    plot_layout(heights = unit(c(68, strip_h, 72), c("null", "mm", "null")))
  height <- 68 + strip_h + 72 + 8
  stopifnot(height <= MAX_HEIGHT)
  plot <- plot &
    theme(plot.tag = element_text(size = TAG_PT, face = "bold", family = FONT))
  name <- "fig-tcell-clone-tracking"
  ggsave(
    file.path(out, paste0(name, ".pdf")),
    plot,
    width = WIDTH,
    height = height,
    units = "mm",
    device = cairo_pdf,
    bg = "white"
  )
  ggsave(
    file.path(out, "qa", paste0(name, ".svg")),
    plot,
    width = WIDTH,
    height = height,
    units = "mm",
    device = svglite::svglite,
    bg = "white"
  )
  ggsave(
    file.path(out, paste0(name, ".png")),
    plot,
    width = WIDTH,
    height = height,
    units = "mm",
    dpi = 300,
    device = ragg::agg_png,
    bg = "white"
  )
  utils::write.csv(
    do.call(rbind, QA),
    file.path(out, "qa", "screenshot-qa.csv"),
    row.names = FALSE
  )
  message("Saved ", name, " (", WIDTH, " x ", round(height, 1), " mm)")
  file.path(out, paste0(name, c(".pdf", ".png")))
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 4L) {
    stop(
      "Usage: figures.R <inputs-dir> <data-dir> <captures-dir> <out-dir>",
      call. = FALSE
    )
  }
  draw_tcell_figure(args[[1]], args[[2]], args[[3]], args[[4]])
}
