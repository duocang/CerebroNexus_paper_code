# What every figure script of the paper shares: the Genome Biology rules as constants, the ggplot theme, the raster
# helper and the writer of a figure. Source it from a figure script; check_figures.R checks the files it writes.
#
#   170 mm (double column) or 85 mm (single column) wide, at most 225 mm high, drawn at final size;
#   vector PDF via cairo_pdf with Arial embedded and text kept as text; panel labels 8 pt bold upright; all other
#   text 7 pt, nothing under 6 pt; lines at least 0.25 pt; colour-blind-safe colours; legends inside the figure,
#   no title or caption in the file; a raster only inside a panel (point clouds), at 300 dpi.
suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork) # the `&` that puts the panel-label theme on every panel
})

WIDTH <- 170 # mm, double column
SINGLE <- 85 # mm, single column
MAX_HEIGHT <- 225 # mm
FONT <- "Arial"
TEXT_PT <- 7
TAG_PT <- 8
MIN_PT <- 6
LINE <- 0.5 / .pt # 0.5 pt in ggplot linewidth units (mm)
TXT <- TEXT_PT / .pt # geom_text size for 7 pt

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
# Embeddings: axis lines kept, coordinates themselves carry no meaning.
theme_embedding <- function() {
  theme_gb() + theme(axis.text = element_blank(), axis.ticks = element_blank())
}
# Point clouds are the only raster parts of a PDF, at 300 dpi.
raster_points <- function(...) ggrastr::rasterise(geom_point(...), dpi = 300)

# Writes `out/<name>.pdf` (cairo_pdf, fonts embedded), `out/<name>.png` (300 dpi) and `out/qa/<name>.svg` (the copy
# check_figures.R reads text sizes and stroke widths from, in pt). `height` in mm.
save_figure_to <- function(out, name, plot, height, width = WIDTH) {
  stopifnot(height <= MAX_HEIGHT)
  plot <- plot &
    theme(plot.tag = element_text(size = TAG_PT, face = "bold", family = FONT))
  dir.create(file.path(out, "qa"), recursive = TRUE, showWarnings = FALSE)
  ggsave(
    file.path(out, paste0(name, ".pdf")),
    plot,
    width = width,
    height = height,
    units = "mm",
    device = cairo_pdf,
    bg = "white"
  )
  ggsave(
    file.path(out, "qa", paste0(name, ".svg")),
    plot,
    width = width,
    height = height,
    units = "mm",
    device = svglite::svglite,
    bg = "white"
  )
  ggsave(
    file.path(out, paste0(name, ".png")),
    plot,
    width = width,
    height = height,
    units = "mm",
    dpi = 300,
    device = ragg::agg_png,
    bg = "white"
  )
  message("Saved ", name, " (", width, " x ", round(height, 1), " mm)")
}
